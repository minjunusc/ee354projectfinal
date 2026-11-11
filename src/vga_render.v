// Pixel renderer. A 3-stage pipeline (clocked at 100 MHz, so the whole pipeline fits inside one
// 25 MHz pixel period) keeps each stage short. hsync/vsync/video_on are delayed to match.
module vga_render(
  input  clk,
  input  [9:0] px, py,
  input  von_i, hs_i, vs_i,
  input  [3:0] state,
  input  [9:0] basket_x, l_x, l_y,
  input  [4:0] l_code,
  input  l_active,
  input  [2:0] letter_idx,
  input  [3:0] word_idx,
  input  [1:0] lives,
  input  [6:0] sec,
  input  flash,
  output reg [3:0] vr = 0, vg = 0, vb = 0,
  output reg hs_o = 1'b1, vs_o = 1'b1
);
  localparam [3:0] ST_START = 4'd0, ST_WIN = 4'd7, ST_OVER = 4'd8;

  //---------------------------------------------------------------- stage 1: geometry
  wire hud     = (state != ST_START);
  wire is_text = (state == ST_START) || (state == ST_WIN) || (state == ST_OVER);
  wire [1:0] kind = (state == ST_START) ? 2'd0 : (state == ST_WIN) ? 2'd1 : 2'd2;

  // Screen text: two lines of 10 characters, each 32x32 (8x8 font at 4x), starting at x=160
  wire line1 = (py >= 10'd160) && (py < 10'd192);
  wire line2 = (py >= 10'd256) && (py < 10'd288);
  wire tx_in = (px >= 10'd160) && (px < 10'd480);
  wire [9:0] txo = px - 10'd160;
  wire [4:0] m_code;
  msg_rom u_msg(.kind(kind), .line(line2), .slot(txo[8:5]), .code(m_code));

  // Target word boxes: 5 slots, stride 64 px, 32x32 glyphs, x from 32, y from 24
  wire [9:0] wrel = px - 10'd32;
  wire [2:0] wi   = wrel[8:6];
  wire w_in = hud && (py >= 10'd24) && (py < 10'd56) && (px >= 10'd32) && (px < 10'd352) && !wrel[5];
  wire [9:0] wyo = py - 10'd24;
  wire [4:0] w_code;
  wire [2:0] w_len;
  word_rom u_wr(.idx(word_idx), .pos(wi), .code(w_code), .len(w_len));

  // Falling letter, 32x32
  wire [9:0] ldx = px - l_x;
  wire [9:0] ldy = py - l_y;
  wire l_in = l_active && (px >= l_x) && (px < l_x + 10'd32) && (py >= l_y) && (py < l_y + 10'd32);

  // Time bar (2 px per second) and lives squares, top right
  wire [9:0] fillw = {2'b00, sec, 1'b0};

  reg s1_von, s1_hs, s1_vs;
  reg s1_text, s1_let, s1_word;
  reg [4:0] s1_tcode, s1_lcode, s1_wcode;
  reg [2:0] s1_trow, s1_tcol, s1_lrow, s1_lcol, s1_wrow, s1_wcol;
  reg [1:0] s1_wstyle;
  reg s1_bk, s1_floor, s1_bar, s1_fill, s1_live, s1_alive, s1_low, s1_flash;

  always @(posedge clk) begin
    s1_von <= von_i;  s1_hs <= hs_i;  s1_vs <= vs_i;

    s1_text  <= is_text && tx_in && (line1 || line2);
    s1_tcode <= m_code;  s1_trow <= py[4:2];  s1_tcol <= px[4:2];

    s1_let   <= l_in;
    s1_lcode <= l_code;  s1_lrow <= ldy[4:2];  s1_lcol <= ldx[4:2];

    s1_word  <= w_in && (wi < w_len);
    s1_wcode <= w_code;  s1_wrow <= wyo[4:2];  s1_wcol <= wrel[4:2];
    s1_wstyle <= (wi < letter_idx) ? 2'd1 : (wi == letter_idx) ? 2'd2 : 2'd0;

    s1_bk    <= hud && (px >= basket_x) && (px < basket_x + 10'd80) && (py >= 10'd432) && (py < 10'd448);
    s1_floor <= (py >= 10'd464);
    s1_bar   <= hud && (py >= 10'd28) && (py < 10'd36) && (px >= 10'd400) && (px < 10'd580);
    s1_fill  <= ((px - 10'd400) < fillw);
    s1_live  <= hud && (py >= 10'd52) && (py < 10'd72) &&
                (((px >= 10'd400) && (px < 10'd420)) ||
                 ((px >= 10'd430) && (px < 10'd450)) ||
                 ((px >= 10'd460) && (px < 10'd480)));
    s1_alive <= (px < 10'd420) ? (lives >= 2'd1) : (px < 10'd450) ? (lives >= 2'd2) : (lives >= 2'd3);
    s1_low   <= (sec <= 7'd15);
    s1_flash <= flash;
  end

  //---------------------------------------------------------------- stage 2: font lookup
  reg [4:0] sel_code;
  reg [2:0] sel_row, sel_col, sel_kind;   // kind: 0 none, 1 text, 2 falling, 3 word dim, 4 word caught, 5 word next
  always @(*) begin
    if (s1_text) begin
      sel_code = s1_tcode; sel_row = s1_trow; sel_col = s1_tcol; sel_kind = 3'd1;
    end else if (s1_let) begin
      sel_code = s1_lcode; sel_row = s1_lrow; sel_col = s1_lcol; sel_kind = 3'd2;
    end else if (s1_word) begin
      sel_code = s1_wcode; sel_row = s1_wrow; sel_col = s1_wcol; sel_kind = 3'd3 + {1'b0, s1_wstyle};
    end else begin
      sel_code = 5'd31; sel_row = 3'd0; sel_col = 3'd0; sel_kind = 3'd0;
    end
  end

  wire [7:0] fbits;
  font_rom u_font(.code(sel_code), .row(sel_row), .bits(fbits));

  reg [7:0] s2_bits;
  reg [2:0] s2_col, s2_kind;
  reg s2_von, s2_hs, s2_vs, s2_bk, s2_floor, s2_bar, s2_fill, s2_live, s2_alive, s2_low, s2_flash;

  always @(posedge clk) begin
    s2_bits <= fbits;  s2_col <= sel_col;  s2_kind <= sel_kind;
    s2_von <= s1_von;  s2_hs <= s1_hs;  s2_vs <= s1_vs;
    s2_bk <= s1_bk;  s2_floor <= s1_floor;  s2_bar <= s1_bar;  s2_fill <= s1_fill;
    s2_live <= s1_live;  s2_alive <= s1_alive;  s2_low <= s1_low;  s2_flash <= s1_flash;
  end

  //---------------------------------------------------------------- stage 3: color
  wire gpix = (s2_kind != 3'd0) && s2_bits[3'd7 - s2_col];

  always @(posedge clk) begin
    hs_o <= s2_hs;
    vs_o <= s2_vs;
    if (!s2_von) {vr, vg, vb} <= 12'h000;
    else if (gpix) begin
      case (s2_kind)
        3'd1:    {vr, vg, vb} <= 12'hFD3;   // screen text: gold
        3'd2:    {vr, vg, vb} <= 12'h6FF;   // falling letter: cyan
        3'd3:    {vr, vg, vb} <= 12'h788;   // word letter not yet caught: dim gray
        3'd4:    {vr, vg, vb} <= 12'hFD3;   // caught: gold
        3'd5:    {vr, vg, vb} <= 12'hFFF;   // next needed: white
        default: {vr, vg, vb} <= 12'hFFF;
      endcase
    end
    else if (s2_bk)                 {vr, vg, vb} <= s2_flash ? 12'hF33 : 12'hDA5;   // basket (red flash on wrong catch)
    else if (s2_live)               {vr, vg, vb} <= s2_alive ? 12'hF33 : 12'h333;   // lives
    else if (s2_bar && s2_fill)     {vr, vg, vb} <= s2_low ? 12'hF33 : 12'h4C8;     // time bar
    else if (s2_bar)                {vr, vg, vb} <= 12'h355;
    else if (s2_floor)              {vr, vg, vb} <= 12'h742;                        // floor
    else                            {vr, vg, vb} <= 12'h132;                        // chalkboard
  end
endmodule
