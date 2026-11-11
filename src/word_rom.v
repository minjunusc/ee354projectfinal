// Auto-generated word list: 16 words, 3-5 letters. Blank positions return 31.
module word_rom(input [3:0] idx, input [2:0] pos, output reg [4:0] code, output reg [2:0] len);
  always @(*) begin
    case (idx)
      4'd0: len = 3'd4;  // CHIP
      4'd1: len = 3'd5;  // LOGIC
      4'd2: len = 3'd4;  // GATE
      4'd3: len = 3'd4;  // WIRE
      4'd4: len = 3'd5;  // CLOCK
      4'd5: len = 3'd5;  // ADDER
      4'd6: len = 3'd5;  // RESET
      4'd7: len = 3'd5;  // STATE
      4'd8: len = 3'd4;  // FPGA
      4'd9: len = 3'd3;  // VGA
      4'd10: len = 3'd5;  // LATCH
      4'd11: len = 3'd5;  // PIXEL
      4'd12: len = 3'd4;  // BYTE
      4'd13: len = 3'd4;  // FLOP
      4'd14: len = 3'd3;  // MUX
      4'd15: len = 3'd4;  // NAND
      default: len = 3'd0;
    endcase
  end
  always @(*) begin
    case ({idx, pos})
      7'd0: code = 5'd2;  // CHIP[0] = C
      7'd1: code = 5'd7;  // CHIP[1] = H
      7'd2: code = 5'd8;  // CHIP[2] = I
      7'd3: code = 5'd15;  // CHIP[3] = P
      7'd8: code = 5'd11;  // LOGIC[0] = L
      7'd9: code = 5'd14;  // LOGIC[1] = O
      7'd10: code = 5'd6;  // LOGIC[2] = G
      7'd11: code = 5'd8;  // LOGIC[3] = I
      7'd12: code = 5'd2;  // LOGIC[4] = C
      7'd16: code = 5'd6;  // GATE[0] = G
      7'd17: code = 5'd0;  // GATE[1] = A
      7'd18: code = 5'd19;  // GATE[2] = T
      7'd19: code = 5'd4;  // GATE[3] = E
      7'd24: code = 5'd22;  // WIRE[0] = W
      7'd25: code = 5'd8;  // WIRE[1] = I
      7'd26: code = 5'd17;  // WIRE[2] = R
      7'd27: code = 5'd4;  // WIRE[3] = E
      7'd32: code = 5'd2;  // CLOCK[0] = C
      7'd33: code = 5'd11;  // CLOCK[1] = L
      7'd34: code = 5'd14;  // CLOCK[2] = O
      7'd35: code = 5'd2;  // CLOCK[3] = C
      7'd36: code = 5'd10;  // CLOCK[4] = K
      7'd40: code = 5'd0;  // ADDER[0] = A
      7'd41: code = 5'd3;  // ADDER[1] = D
      7'd42: code = 5'd3;  // ADDER[2] = D
      7'd43: code = 5'd4;  // ADDER[3] = E
      7'd44: code = 5'd17;  // ADDER[4] = R
      7'd48: code = 5'd17;  // RESET[0] = R
      7'd49: code = 5'd4;  // RESET[1] = E
      7'd50: code = 5'd18;  // RESET[2] = S
      7'd51: code = 5'd4;  // RESET[3] = E
      7'd52: code = 5'd19;  // RESET[4] = T
      7'd56: code = 5'd18;  // STATE[0] = S
      7'd57: code = 5'd19;  // STATE[1] = T
      7'd58: code = 5'd0;  // STATE[2] = A
      7'd59: code = 5'd19;  // STATE[3] = T
      7'd60: code = 5'd4;  // STATE[4] = E
      7'd64: code = 5'd5;  // FPGA[0] = F
      7'd65: code = 5'd15;  // FPGA[1] = P
      7'd66: code = 5'd6;  // FPGA[2] = G
      7'd67: code = 5'd0;  // FPGA[3] = A
      7'd72: code = 5'd21;  // VGA[0] = V
      7'd73: code = 5'd6;  // VGA[1] = G
      7'd74: code = 5'd0;  // VGA[2] = A
      7'd80: code = 5'd11;  // LATCH[0] = L
      7'd81: code = 5'd0;  // LATCH[1] = A
      7'd82: code = 5'd19;  // LATCH[2] = T
      7'd83: code = 5'd2;  // LATCH[3] = C
      7'd84: code = 5'd7;  // LATCH[4] = H
      7'd88: code = 5'd15;  // PIXEL[0] = P
      7'd89: code = 5'd8;  // PIXEL[1] = I
      7'd90: code = 5'd23;  // PIXEL[2] = X
      7'd91: code = 5'd4;  // PIXEL[3] = E
      7'd92: code = 5'd11;  // PIXEL[4] = L
      7'd96: code = 5'd1;  // BYTE[0] = B
      7'd97: code = 5'd24;  // BYTE[1] = Y
      7'd98: code = 5'd19;  // BYTE[2] = T
      7'd99: code = 5'd4;  // BYTE[3] = E
      7'd104: code = 5'd5;  // FLOP[0] = F
      7'd105: code = 5'd11;  // FLOP[1] = L
      7'd106: code = 5'd14;  // FLOP[2] = O
      7'd107: code = 5'd15;  // FLOP[3] = P
      7'd112: code = 5'd12;  // MUX[0] = M
      7'd113: code = 5'd20;  // MUX[1] = U
      7'd114: code = 5'd23;  // MUX[2] = X
      7'd120: code = 5'd13;  // NAND[0] = N
      7'd121: code = 5'd0;  // NAND[1] = A
      7'd122: code = 5'd13;  // NAND[2] = N
      7'd123: code = 5'd3;  // NAND[3] = D
      default: code = 5'd31;
    endcase
  end
endmodule
