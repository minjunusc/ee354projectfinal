`timescale 1ns/1ps
// Game-logic testbench: frame_tick is forced every 20 clocks so whole games run in a fraction of a second.
// Test 1: a perfect player wins.   Test 2: an idle player on Easy runs out of time (the parked basket may still catch a few letters).
// Test 3: a player who chases wrong letters runs out of lives.
module tb_game;
  reg clk = 0;
  always #5 clk = ~clk;

  reg reset = 1, frame_tick = 0, btnl = 0, btnr = 0, btnc_p = 0;
  reg [1:0] diff = 2'd0;
  reg [15:0] rnd = 16'hACE1;
  always @(posedge clk) rnd <= {rnd[14:0], rnd[15] ^ rnd[14] ^ rnd[12] ^ rnd[3]};

  wire [3:0] state, word_idx;
  wire [9:0] basket_x, l_x, l_y, score;
  wire [4:0] l_code, needed;
  wire l_active, flash;
  wire [2:0] letter_idx, words_done;
  wire [1:0] lives;
  wire [6:0] sec;

  game_logic dut(.clk(clk), .reset(reset), .frame_tick(frame_tick), .btnl(btnl), .btnr(btnr),
    .btnc_p(btnc_p), .diff(diff), .rnd(rnd), .state(state), .basket_x(basket_x), .l_x(l_x), .l_y(l_y),
    .l_code(l_code), .l_active(l_active), .letter_idx(letter_idx), .word_idx(word_idx), .lives(lives),
    .score(score), .words_done(words_done), .sec(sec), .flash(flash), .needed(needed));

  integer tcnt = 0;
  always @(posedge clk) begin
    tcnt <= tcnt + 1;
    frame_tick <= ((tcnt % 20) == 19);
  end

  // player: mode 0 = idle, 1 = catch only needed letters, 2 = chase wrong letters
  integer mode = 0;
  wire correct = (l_code == needed);
  wire [9:0] lc = l_x + 10'd16;
  wire [9:0] bc = basket_x + 10'd40;
  task chase;
    begin
      if (lc > bc + 10'd8)      begin btnr <= 1; btnl <= 0; end
      else if (lc + 10'd8 < bc) begin btnl <= 1; btnr <= 0; end
      else                      begin btnl <= 0; btnr <= 0; end
    end
  endtask
  task avoid;
    begin
      if (l_x < 10'd320) begin btnr <= 1; btnl <= 0; end
      else               begin btnl <= 1; btnr <= 0; end
    end
  endtask
  always @(posedge clk) if (frame_tick) begin
    if (mode == 0 || !l_active) begin btnl <= 0; btnr <= 0; end
    else if (mode == 1) begin if (correct) chase; else avoid; end
    else                begin if (!correct) chase; else avoid; end
  end

  integer cyc, errors = 0;
  task press;
    begin
      @(posedge clk); btnc_p <= 1;
      @(posedge clk); btnc_p <= 0;
    end
  endtask
  task run_game(input integer m, input [1:0] d);
    begin
      mode = m; diff = d;
      reset = 1; repeat (5) @(posedge clk); reset = 0;
      repeat (5) @(posedge clk);
      press;
      cyc = 0;
      while (state != 4'd7 && state != 4'd8 && cyc < 4000000) begin
        @(posedge clk); cyc = cyc + 1;
      end
      $display("  end state=%0d words=%0d score=%0d lives=%0d sec=%0d (%0d clocks)",
               state, words_done, score, lives, sec, cyc);
    end
  endtask

  initial begin
    $display("Test 1: perfect player, Easy");
    run_game(1, 2'd0);
    if (state !== 4'd7 || words_done !== 3'd5) begin errors = errors + 1; $display("  FAIL: expected WIN with 5 words"); end
    else $display("  PASS");

    $display("Test 2: idle player, Easy (expect timeout with a life left)");
    run_game(0, 2'd0);
    if (state !== 4'd8 || sec !== 7'd0 || lives === 2'd0) begin errors = errors + 1; $display("  FAIL"); end
    else $display("  PASS");

    $display("Test 3: player chases wrong letters, Easy (expect lives = 0)");
    run_game(2, 2'd0);
    if (state !== 4'd8 || lives !== 2'd0) begin errors = errors + 1; $display("  FAIL"); end
    else $display("  PASS");

    $display("Test 4: idle player, Hard (missed needed letters cost lives)");
    run_game(0, 2'd2);
    if (state !== 4'd8) begin errors = errors + 1; $display("  FAIL"); end
    else $display("  PASS");

    if (errors == 0) $display("ALL TESTS PASSED"); else $display("%0d TEST(S) FAILED", errors);
    $finish;
  end
endmodule
