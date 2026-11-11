`timescale 1ns/1ps
// Top-level smoke test: checks VGA timing (line = 800 pixels, frame = 525 lines) and that the
// start screen actually draws pixels. Debounce width is shrunk so the button press is quick.
module tb_top;
  reg clk = 0;
  always #5 clk = ~clk;

  reg [2:0] sw = 3'b000;
  reg btnl = 0, btnr = 0, btnc = 0;
  wire [3:0] r, g, b;
  wire hs, vs, dp;
  wire [15:0] ld;
  wire [6:0] seg;
  wire [7:0] an;

  spell_drop_top #(.DB(3)) dut(.ClkPort(clk), .Sw(sw), .BtnL(btnl), .BtnR(btnr), .BtnC(btnc),
    .vgaRed(r), .vgaGreen(g), .vgaBlue(b), .Hsync(hs), .Vsync(vs), .Ld(ld), .Seg(seg), .Dp(dp), .An(an));

  integer t_last_h = 0, t_last_v = 0, now = 0, errors = 0, lit = 0, lines_seen = 0;
  reg hs_d = 1, vs_d = 1;
  always @(posedge clk) begin
    now <= now + 1;
    hs_d <= hs;  vs_d <= vs;
    if (hs_d && !hs) begin
      if (t_last_h != 0 && (now - t_last_h) != 3200) begin errors = errors + 1; $display("bad hsync period %0d", now - t_last_h); end
      t_last_h <= now; lines_seen <= lines_seen + 1;
    end
    if (vs_d && !vs) begin
      if (t_last_v != 0) $display("vsync period = %0d clocks (expect %0d)", now - t_last_v, 3200 * 525);
      if (t_last_v != 0 && (now - t_last_v) != 3200 * 525) errors = errors + 1;
      t_last_v <= now;
    end
    if (^{r, g, b} === 1'bx && now > 100) errors = errors + 1;
    if (({r, g, b} != 12'h000) && ({r, g, b} != 12'h132)) lit <= lit + 1;
  end

  initial begin
    sw[0] = 1; repeat (20) @(posedge clk); sw[0] = 0;
    // run ~2.3 frames on the start screen
    repeat (3900000) @(posedge clk);
    $display("pixels that are neither black nor background: %0d (start-screen text)", lit);
    if (lit == 0) begin errors = errors + 1; $display("FAIL: nothing drawn"); end
    // press BtnC and confirm the game leaves START
    btnc = 1; repeat (200) @(posedge clk); btnc = 0;
    repeat (100) @(posedge clk);
    $display("state after BtnC = %0d (expect 2 = PLAY)", dut.u_game.state);
    if (dut.u_game.state !== 4'd2) errors = errors + 1;
    if (errors == 0) $display("TOP SMOKE TEST PASSED"); else $display("%0d ERROR(S)", errors);
    $finish;
  end
endmodule
