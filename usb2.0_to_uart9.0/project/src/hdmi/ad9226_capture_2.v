module ad9226_capture_2(
input dco, 
input [11:0] din, 
output reg [15:0] wdata, 
output reg we
);
  always @(posedge dco) begin
//if 
wdata <= {4'b0,din}; 
we <= 1'b1; //
//else if
end
endmodule
