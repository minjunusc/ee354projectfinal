`timescale 1ns/1ps

// Desktop preview bridge. Drive gameplay directly at 60 frames per second and
// expose the state and display ROMs over stdin/stdout for the desktop renderer.
module tb_play;
  localparam STDIN = 32'h80000000;

  reg clk = 0;
  reg reset = 0, frame_tick = 0, left = 0, right = 0, start = 0;
  reg [1:0] difficulty = 0;
  reg [15:0] rnd = 16'hACE1;
  always @(posedge clk) rnd <= {rnd[14:0], rnd[15] ^ rnd[14] ^ rnd[12] ^ rnd[3]};

  wire [3:0] state, word_idx;
  wire [9:0] basket_x, letter_x, letter_y, score;
  wire [4:0] letter_code;
  wire letter_active, flash;
  wire [2:0] letter_idx, words_done;
  wire [1:0] lives;
  wire [6:0] seconds_left;

  game_logic game(
    .clk(clk), .reset(reset), .frame_tick(frame_tick), .btnl(left), .btnr(right),
    .btnc_p(start), .diff(difficulty), .rnd(rnd), .state(state), .basket_x(basket_x),
    .l_x(letter_x), .l_y(letter_y), .l_code(letter_code), .l_active(letter_active),
    .letter_idx(letter_idx), .word_idx(word_idx), .lives(lives), .score(score),
    .words_done(words_done), .sec(seconds_left), .flash(flash), .needed()
  );

  reg [4:0] font_code;
  reg [2:0] font_row;
  wire [7:0] font_bits;
  font_rom font(.code(font_code), .row(font_row), .bits(font_bits));

  reg [3:0] target_word_idx;
  reg [2:0] target_pos;
  wire [4:0] target_code;
  wire [2:0] target_len;
  word_rom target(.idx(target_word_idx), .pos(target_pos), .code(target_code), .len(target_len));

  wire [1:0] message_kind = (state == 4'd0) ? 2'd0 : (state == 4'd7) ? 2'd1 : 2'd2;
  reg message_line;
  reg [3:0] message_slot;
  wire [4:0] message_code;
  msg_rom message(.kind(message_kind), .line(message_line), .slot(message_slot), .code(message_code));

  task clock_once;
    begin
      #5 clk = 1;
      #5 clk = 0;
    end
  endtask

  task send_frame;
    integer pos, line, slot;
    begin
      target_word_idx = word_idx;
      target_pos = 0;
      #1;
      $write("FRAME %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d",
             state, basket_x, letter_x, letter_y, letter_code, letter_active, letter_idx,
             lives, seconds_left, flash, score, words_done, target_len);
      for (pos = 0; pos < 5; pos = pos + 1) begin
        target_pos = pos[2:0];
        #1;
        $write(" %0d", target_code);
      end
      for (line = 0; line < 2; line = line + 1) begin
        message_line = line[0];
        for (slot = 0; slot < 10; slot = slot + 1) begin
          message_slot = slot[3:0];
          #1;
          $write(" %0d", message_code);
        end
      end
      $display("");
      $fflush();
    end
  endtask

  integer code, row, bytes_read;
  reg [8*128-1:0] command;
  initial begin
    for (code = 0; code < 32; code = code + 1) begin
      for (row = 0; row < 8; row = row + 1) begin
        font_code = code[4:0];
        font_row = row[2:0];
        #1;
        $display("FONT %0d %0d %0d", code, row, font_bits);
      end
    end
    $display("READY");
    $fflush();

    bytes_read = $fgets(command, STDIN);
    while (bytes_read != 0) begin
      if ($sscanf(command, "%d %d %d %d %d", reset, left, right, start, difficulty) != 5)
        $fatal(1, "Expected reset, left, right, start, and difficulty");
      frame_tick = 1;
      clock_once;
      frame_tick = 0;
      start = 0;
      // A completed word may need CORR -> WDONE -> PICK -> PLAY to settle.
      repeat (3) clock_once;
      send_frame;
      bytes_read = $fgets(command, STDIN);
    end
  end
endmodule
