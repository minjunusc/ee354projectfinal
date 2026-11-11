// Synchronizer + debouncer. `level` is the debounced input, `pulse` is high for one clock on a rising edge.
module debounce #(parameter N = 20)   // N=20 -> about 10 ms at 100 MHz
(
  input  clk,
  input  in,
  output reg level = 1'b0,
  output pulse
);
  reg s0 = 1'b0, s1 = 1'b0, prev = 1'b0;
  reg [N-1:0] cnt = 0;

  always @(posedge clk) begin
    s0 <= in;
    s1 <= s0;
    if (s1 == level) cnt <= 0;
    else begin
      cnt <= cnt + 1'b1;
      if (&cnt) begin
        level <= s1;
        cnt   <= 0;
      end
    end
    prev <= level;
  end

  assign pulse = level & ~prev;
endmodule
