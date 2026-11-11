// Spell Drop game FSM and datapath.
// All gameplay updates happen on `frame_tick` (about 60 Hz). Letters fall one at a time.
module game_logic #(
  parameter [2:0] TARGET_WORDS  = 3'd5,
  parameter [6:0] START_SECONDS = 7'd90
)(
  input  clk,
  input  reset,
  input  frame_tick,
  input  btnl,            // debounced levels
  input  btnr,
  input  btnc_p,          // single-clock pulse
  input  [1:0] diff,      // 0 = easy, 1 = medium, 2/3 = hard
  input  [15:0] rnd,      // LFSR value
  output reg [3:0] state = 4'd0,
  output reg [9:0] basket_x = 10'd280,
  output reg [9:0] l_x = 10'd0,
  output reg [9:0] l_y = 10'd0,
  output reg [4:0] l_code = 5'd0,
  output reg l_active = 1'b0,
  output reg [2:0] letter_idx = 3'd0,
  output reg [3:0] word_idx = 4'd0,
  output reg [1:0] lives = 2'd0,
  output reg [9:0] score = 10'd0,
  output reg [2:0] words_done = 3'd0,
  output reg [6:0] sec = 7'd0,
  output reg flash = 1'b0,
  output [4:0] needed
);
  // State encoding (also shown on LEDs Ld[7:4])
  localparam [3:0] ST_START = 4'd0, ST_PICK = 4'd1, ST_PLAY = 4'd2, ST_CORR = 4'd3,
                   ST_WRONG = 4'd4, ST_MISS = 4'd5, ST_WDONE = 4'd6, ST_WIN = 4'd7, ST_OVER = 4'd8;

  localparam [9:0] STEP = 10'd8, MAXBX = 10'd560, BASKET_W = 10'd80;
  localparam [9:0] CATCH_TOP = 10'd432, CATCH_END = 10'd456, FLOOR_Y = 10'd464, SPAWN_Y = 10'd80;

  wire [2:0] word_len;
  word_rom u_words(.idx(word_idx), .pos(letter_idx), .code(needed), .len(word_len));

  wire hard = diff[1];
  wire [3:0] base_speed = (diff == 2'd0) ? 4'd3 : (diff == 2'd1) ? 4'd4 : 4'd5;
  wire [3:0] speed = base_speed + {1'b0, words_done};

  reg [5:0] frame_cnt = 6'd0;
  reg [5:0] spawn_cd  = 6'd0;
  reg [1:0] miss_run  = 2'd0;   // distractors spawned since the last needed letter
  reg [4:0] flash_cnt = 5'd0;

  // blocking temporaries
  reg [9:0] ny, nbot;
  reg       overlap, timeout;
  reg [4:0] d;
  reg [3:0] cand;

  always @(posedge clk) begin
    if (reset) begin
      state <= ST_START;
      l_active <= 1'b0;
      basket_x <= 10'd280;
      flash <= 1'b0;
      flash_cnt <= 5'd0;
    end else begin
      case (state)
        //------------------------------------------------------------
        ST_START: begin
          l_active <= 1'b0;
          basket_x <= 10'd280;
          if (btnc_p) begin
            lives <= 2'd3;
            score <= 10'd0;
            words_done <= 3'd0;
            sec <= START_SECONDS;
            frame_cnt <= 6'd0;
            flash <= 1'b0;
            flash_cnt <= 5'd0;
            state <= ST_PICK;
          end
        end
        //------------------------------------------------------------
        ST_PICK: begin
          cand = rnd[3:0];
          if (cand == word_idx) cand = cand + 4'd1;   // never repeat the previous word
          word_idx   <= cand;
          letter_idx <= 3'd0;
          l_active   <= 1'b0;
          miss_run   <= 2'd0;
          spawn_cd   <= 6'd30;
          state      <= ST_PLAY;
        end
        //------------------------------------------------------------
        ST_PLAY: begin
          if (frame_tick) begin
            timeout = 1'b0;

            // basket movement
            if (btnl && !btnr)
              basket_x <= (basket_x >= STEP) ? (basket_x - STEP) : 10'd0;
            else if (btnr && !btnl)
              basket_x <= (basket_x <= MAXBX - STEP) ? (basket_x + STEP) : MAXBX;

            // wrong-catch flash
            if (flash_cnt != 5'd0) begin
              flash_cnt <= flash_cnt - 1'b1;
              if (flash_cnt == 5'd1) flash <= 1'b0;
            end

            // countdown timer
            if (frame_cnt == 6'd59) begin
              frame_cnt <= 6'd0;
              if (sec <= 7'd1) begin
                sec <= 7'd0;
                timeout = 1'b1;
                l_active <= 1'b0;
                state <= ST_OVER;
              end else sec <= sec - 1'b1;
            end else frame_cnt <= frame_cnt + 1'b1;

            // falling letter
            if (!timeout) begin
              if (!l_active) begin
                if (spawn_cd != 6'd0) spawn_cd <= spawn_cd - 1'b1;
                else begin
                  // distractor letter: any letter except the needed one
                  d = rnd[12:8];
                  if (d >= 5'd26) d = d - 5'd26;
                  if (d == needed) d = (d == 5'd25) ? 5'd0 : d + 5'd1;

                  l_active <= 1'b1;
                  l_y <= SPAWN_Y;
                  l_x <= {1'b0, rnd[3:0], 5'b0} + {2'b0, rnd[3:0], 3'b0} + 10'd4;  // column*40 + 4
                  if (rnd[7:5] < 3'd4 || miss_run == 2'd2) begin
                    l_code   <= needed;      // guarantees the game is always winnable
                    miss_run <= 2'd0;
                  end else begin
                    l_code   <= d;
                    miss_run <= miss_run + 1'b1;
                  end
                end
              end else begin
                ny   = l_y + {6'd0, speed};
                nbot = ny + 10'd32;
                overlap = ((l_x + 10'd32) > basket_x) && (l_x < (basket_x + BASKET_W));
                l_y <= ny;
                if (nbot >= CATCH_TOP && nbot < CATCH_END && overlap) begin
                  l_active <= 1'b0;
                  state <= (l_code == needed) ? ST_CORR : ST_WRONG;
                end else if (nbot >= FLOOR_Y) begin
                  l_active <= 1'b0;
                  if (l_code == needed) state <= ST_MISS;
                  else spawn_cd <= 6'd12;
                end
              end
            end
          end
        end
        //------------------------------------------------------------
        ST_CORR: begin
          score <= score + 10'd1;
          letter_idx <= letter_idx + 3'd1;
          if ((letter_idx + 3'd1) == word_len) state <= ST_WDONE;
          else begin
            spawn_cd <= 6'd8;
            state <= ST_PLAY;
          end
        end
        //------------------------------------------------------------
        ST_WRONG: begin
          flash <= 1'b1;
          flash_cnt <= 5'd20;
          if (hard) letter_idx <= 3'd0;       // hard: wrong letter also resets word progress
          spawn_cd <= 6'd15;
          if (lives <= 2'd1) begin
            lives <= 2'd0;
            state <= ST_OVER;
          end else begin
            lives <= lives - 2'd1;
            state <= ST_PLAY;
          end
        end
        //------------------------------------------------------------
        ST_MISS: begin
          spawn_cd <= 6'd12;
          if (hard) begin                     // hard: dropping the needed letter costs a life
            flash <= 1'b1;
            flash_cnt <= 5'd20;
            if (lives <= 2'd1) begin
              lives <= 2'd0;
              state <= ST_OVER;
            end else begin
              lives <= lives - 2'd1;
              state <= ST_PLAY;
            end
          end else state <= ST_PLAY;
        end
        //------------------------------------------------------------
        ST_WDONE: begin
          words_done <= words_done + 3'd1;
          score <= score + 10'd5;
          if ((words_done + 3'd1) == TARGET_WORDS) state <= ST_WIN;
          else state <= ST_PICK;
        end
        //------------------------------------------------------------
        ST_WIN, ST_OVER: begin
          l_active <= 1'b0;
          if (btnc_p) state <= ST_START;
        end
        //------------------------------------------------------------
        default: state <= ST_START;
      endcase
    end
  end
endmodule
