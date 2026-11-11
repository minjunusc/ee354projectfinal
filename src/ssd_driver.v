// Time-multiplexed 8-digit seven-segment driver. Each digit is a 4-bit BCD/hex nibble.
// digits[31:28] is the leftmost digit (An7), digits[3:0] the rightmost (An0). Outputs are active low.
module ssd_driver(
  input  clk,
  input  [31:0] digits,
  input  [7:0]  blank,       // 1 = turn that digit off
  output reg [6:0] seg,      // seg[0]=a ... seg[6]=g
  output reg [7:0] an,
  output dp
);
  reg [18:0] cnt = 0;
  always @(posedge clk) cnt <= cnt + 1'b1;
  wire [2:0] sel = cnt[18:16];

  reg [3:0] nib;
  always @(*) begin
    nib = digits[sel*4 +: 4];
    an  = 8'hFF;
    if (!blank[sel]) an[sel] = 1'b0;
    case (nib)                     // {g,f,e,d,c,b,a}, 0 = on
      4'h0: seg = 7'b1000000;
      4'h1: seg = 7'b1111001;
      4'h2: seg = 7'b0100100;
      4'h3: seg = 7'b0110000;
      4'h4: seg = 7'b0011001;
      4'h5: seg = 7'b0010010;
      4'h6: seg = 7'b0000010;
      4'h7: seg = 7'b1111000;
      4'h8: seg = 7'b0000000;
      4'h9: seg = 7'b0010000;
      default: seg = 7'b1111111;
    endcase
  end
  assign dp = 1'b1;
endmodule
