module which(
    input [1:0] adc_or_celiang,
    input       frq,
    input       adc,       
    output reg  uart_rxd
);
always@(*) begin
    // 默认值
    uart_rxd = 0;
    case(adc_or_celiang)
        8'd1: begin  
            uart_rxd = frq;
        end
        8'd2: begin  
            uart_rxd = adc;
        end
    endcase
end
    
endmodule