// 640x480 @ ~60 Hz VGA timing from the 100 MHz clock (pixel rate 25 MHz via a clock enable).
// hcount/vcount are the pixel coordinates; they change once every 4 clocks.
module vga_sync(
  input  clk,
  output reg [9:0] hcount = 0,
  output reg [9:0] vcount = 0,
  output hs,
  output vs,
  output video_on,
  output reg frame_tick = 1'b0   // one-clock pulse once per frame (start of vertical blanking)
);
  reg [1:0] div = 2'd0;
  wire ce = (div == 2'd3);

  always @(posedge clk) begin
    div <= div + 1'b1;
    frame_tick <= 1'b0;
    if (ce) begin
      if (hcount == 10'd799) begin
        hcount <= 10'd0;
        if (vcount == 10'd524) vcount <= 10'd0;
        else                   vcount <= vcount + 1'b1;
      end else begin
        hcount <= hcount + 1'b1;
      end
      if (hcount == 10'd0 && vcount == 10'd480) frame_tick <= 1'b1;
    end
  end

  assign hs = ~((hcount >= 10'd656) && (hcount < 10'd752));
  assign vs = ~((vcount >= 10'd490) && (vcount < 10'd492));
  assign video_on = (hcount < 10'd640) && (vcount < 10'd480);
endmodule
