module select_protocol(
    input [2:0] mode_sel,
    input     I2C_SCL,      //I2C时钟线
    input     uart_clk_bit, //UART时钟线
    input     spi_sclk,     //SPI时钟线

    input     I2C_SDA,   // I2C数据线
    input     uart_txd,  //I2C数据线
    input     spi_mosi,  //SPI数据线     
    
    output reg clk_m,
    output reg data_m
);
always@(*) begin
    // 默认值
    clk_m = 0;
    data_m = 0;
    case(mode_sel)
        3'd0: begin  
            clk_m = uart_clk_bit;
            data_m = uart_txd;
        end
        3'd1: begin  
            clk_m = spi_sclk;
            data_m = spi_mosi;
        end
        3'd2: begin  
            clk_m = I2C_SCL;
            data_m = I2C_SDA;
        end 
        default: begin
             clk_m = uart_clk_bit;
            data_m = uart_txd;  
        end
    endcase
end
    
endmodule