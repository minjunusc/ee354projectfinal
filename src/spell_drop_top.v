// Spell Drop - EE354 final project top level (Nexys A7).
//   BtnL / BtnR : move basket       BtnC : start / return from end screen
//   Sw[0]       : reset             Sw[2:1] : difficulty 00 easy, 01 medium, 1x hard
//   Ld[2:0]     : lives             Ld[7:4] : game state (debug)      Ld[15:11] : words completed
//   SSD         : An7-An6 seconds left, An4 words completed, An3-An0 score
module spell_drop_top #(parameter DB = 20)(   // DB = debounce counter width (use a small value in simulation)
  input  ClkPort,
  input  [2:0] Sw,
  input  BtnL, BtnR, BtnC,
  output [3:0] vgaRed, vgaGreen, vgaBlue,
  output Hsync, Vsync,
  output [15:0] Ld,
  output [6:0] Seg,
  output Dp,
  output [7:0] An
);
  wire clk = ClkPort;

  // --- input conditioning
  reg r0 = 1'b0, r1 = 1'b0;
  reg [1:0] d0 = 2'b00, d1 = 2'b00;
  always @(posedge clk) begin
    r0 <= Sw[0];  r1 <= r0;
    d0 <= Sw[2:1]; d1 <= d0;
  end
  wire reset = r1;
  wire [1:0] diff = d1;

  wire btnl, btnr, btnc, btnc_p;
  debounce #(.N(DB)) u_dbl(.clk(clk), .in(BtnL), .level(btnl), .pulse());
  debounce #(.N(DB)) u_dbr(.clk(clk), .in(BtnR), .level(btnr), .pulse());
  debounce #(.N(DB)) u_dbc(.clk(clk), .in(BtnC), .level(btnc), .pulse(btnc_p));

  // --- pseudo-random source (free-running 16-bit LFSR, x^16 + x^15 + x^13 + x^4 + 1)
  reg [15:0] lfsr = 16'hACE1;
  always @(posedge clk) lfsr <= {lfsr[14:0], lfsr[15] ^ lfsr[14] ^ lfsr[12] ^ lfsr[3]};

  // --- video timing
  wire [9:0] hc, vc;
  wire hs, vs, von, frame_tick;
  vga_sync u_sync(.clk(clk), .hcount(hc), .vcount(vc), .hs(hs), .vs(vs), .video_on(von), .frame_tick(frame_tick));

  // --- game
  wire [3:0] state;
  wire [9:0] basket_x, l_x, l_y, score;
  wire [4:0] l_code, needed;
  wire l_active, flash;
  wire [2:0] letter_idx, words_done;
  wire [3:0] word_idx;
  wire [1:0] lives;
  wire [6:0] sec;

  game_logic u_game(
    .clk(clk), .reset(reset), .frame_tick(frame_tick),
    .btnl(btnl), .btnr(btnr), .btnc_p(btnc_p), .diff(diff), .rnd(lfsr),
    .state(state), .basket_x(basket_x), .l_x(l_x), .l_y(l_y), .l_code(l_code), .l_active(l_active),
    .letter_idx(letter_idx), .word_idx(word_idx), .lives(lives), .score(score),
    .words_done(words_done), .sec(sec), .flash(flash), .needed(needed));

  // --- video out
  vga_render u_render(
    .clk(clk), .px(hc), .py(vc), .von_i(von), .hs_i(hs), .vs_i(vs),
    .state(state), .basket_x(basket_x), .l_x(l_x), .l_y(l_y), .l_code(l_code), .l_active(l_active),
    .letter_idx(letter_idx), .word_idx(word_idx), .lives(lives), .sec(sec), .flash(flash),
    .vr(vgaRed), .vg(vgaGreen), .vb(vgaBlue), .hs_o(Hsync), .vs_o(Vsync));

  // --- seven-segment display
  wire [3:0] sec_t = sec / 7'd10;
  wire [3:0] sec_o = sec % 7'd10;
  wire [3:0] sc3 = score / 10'd1000;
  wire [3:0] sc2 = (score / 10'd100) % 10'd10;
  wire [3:0] sc1 = (score / 10'd10) % 10'd10;
  wire [3:0] sc0 = score % 10'd10;
  wire [31:0] digits = {sec_t, sec_o, 4'h0, {1'b0, words_done}, sc3, sc2, sc1, sc0};
  wire [7:0]  blank  = {1'b0, 1'b0, 1'b1, 1'b0, (sc3 == 4'd0), 3'b000};
  ssd_driver u_ssd(.clk(clk), .digits(digits), .blank(blank), .seg(Seg), .an(An), .dp(Dp));

  // --- LEDs
  assign Ld[2:0]   = {lives == 2'd3, lives >= 2'd2, lives >= 2'd1};
  assign Ld[3]     = 1'b0;
  assign Ld[7:4]   = state;
  assign Ld[10:8]  = 3'b000;
  assign Ld[15:11] = {words_done >= 3'd5, words_done >= 3'd4, words_done >= 3'd3, words_done >= 3'd2, words_done >= 3'd1};
endmodule
