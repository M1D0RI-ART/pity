module selector(
    input       s_clk,
    input       rst, 
    input       button,
    input    [2:0] sel,
    output reg  sel_tx_busy,
    input       sel_rx_dval,
    input [7:0] sel_rx_data,
    
    input       sel_uart_tx_busy,
    output reg  sel_uart_rx_dval,
    output reg  [15:0] sel_uart_rx_data,

    input       sel_spi_tx_busy,
    output reg  sel_spi_rx_dval,
    output reg  [15:0] sel_spi_rx_data,

    input       sel_i2c_tx_busy,
    output reg  sel_i2c_rx_dval,
    output reg  [15:0] sel_i2c_rx_data,
 
    input       sel_pwm_tx_busy,
    output reg  sel_pwm_rx_dval,
    output reg  [15:0] sel_pwm_rx_data,

    input       sel_dac_tx_busy,
    output reg  sel_dac_rx_dval,
    output reg  [15:0] sel_dac_rx_data


);


//always@(posedge s_clk or posedge rst) begin
//    if(rst)begin
//       sel <= 2'b0;
//    end
//    else if(button == 1)begin
//       sel <= sel+2'b1;
//    end
//end

/*always@(posedge s_clk or posedge rst) begin
     if(rst)begin
        sel_tx_busy <= 1'b0;
        sel_uart_rx_dval <= 1'b0;
        sel_uart_rx_data <= 16'd0;
        sel_spi_rx_dval <= 1'b0;
        sel_spi_rx_data <= 16'd0;
        sel_i2c_rx_dval <= 1'b0;
        sel_i2c_rx_data <= 16'd0;
        sel_pwm_rx_dval <= 1'b0;
        sel_pwm_rx_data <= 16'd0;
    end
    else if(sel==2'b00)begin
       sel_tx_busy <= sel_uart_tx_busy;
       sel_uart_rx_dval <= sel_rx_dval;
       sel_uart_rx_data <= {8'd0,sel_rx_data};
       
       sel_spi_rx_dval <= 1'b0;
       sel_spi_rx_data <= 16'd0;
       
       sel_i2c_rx_dval <= 1'b0;
       sel_i2c_rx_data <= 16'd0;

       sel_pwm_rx_dval <= 1'b0;
       sel_pwm_rx_data <= 16'd0;
    end
    else if(sel==2'b01)begin
       sel_tx_busy <= sel_spi_tx_busy;
       sel_spi_rx_dval <= sel_rx_dval;
       sel_spi_rx_data <= {8'd0,sel_rx_data};

       sel_uart_rx_dval <= 1'b0;
       sel_uart_rx_data <= 16'd0;
       
       sel_i2c_rx_dval <= 1'b0;
       sel_i2c_rx_data <= 16'd0;

       sel_pwm_rx_dval <= 1'b0;
       sel_pwm_rx_data <= 16'd0;
    end
    else if(sel==2'b10)begin
       sel_tx_busy <= sel_i2c_tx_busy;
       sel_i2c_rx_dval <= sel_rx_dval;
       sel_i2c_rx_data <= {8'd0,sel_rx_data};

       sel_uart_rx_dval <= 1'b0;
       sel_uart_rx_data <= 16'd0;
       
       sel_spi_rx_dval <= 1'b0;
       sel_spi_rx_data <= 16'd0;

       sel_pwm_rx_dval <= 1'b0;
       sel_pwm_rx_data <= 16'd0;
    end
     else if( sel== 2'b11)begin
       sel_tx_busy <= sel_pwm_tx_busy;
       sel_pwm_rx_dval <= sel_rx_dval;
       sel_pwm_rx_data <= {8'd0,sel_rx_data};

       sel_uart_rx_dval <= 1'b0;
       sel_uart_rx_data <= 16'd0;
       
       sel_spi_rx_dval <= 1'b0;
       sel_spi_rx_data <= 16'd0;

       sel_i2c_rx_dval <= 1'b0;
       sel_i2c_rx_data <= 16'd0;
    end
end
*/
always@(*) begin
    // 默认值
    sel_tx_busy = 1'b0;
    sel_uart_rx_dval = 1'b0;
    sel_uart_rx_data = 16'd0;
    sel_spi_rx_dval = 1'b0;
    sel_spi_rx_data = 16'd0;
    sel_i2c_rx_dval = 1'b0;
    sel_i2c_rx_data = 16'd0;
    sel_pwm_rx_dval = 1'b0;
    sel_pwm_rx_data = 16'd0;
    sel_dac_rx_dval = 1'b0;
    sel_dac_rx_data = 16'd0;
    
    case(sel)
        3'b000: begin
            sel_tx_busy = sel_uart_tx_busy;
            sel_uart_rx_dval = sel_rx_dval;
            sel_uart_rx_data = {8'd0, sel_rx_data};
        end
        3'b001: begin
            sel_tx_busy = sel_spi_tx_busy;
            sel_spi_rx_dval = sel_rx_dval;
            sel_spi_rx_data = {8'd0, sel_rx_data};
        end
        3'b010: begin
            sel_tx_busy = sel_i2c_tx_busy;
            sel_i2c_rx_dval = sel_rx_dval;
            sel_i2c_rx_data = {8'd0, sel_rx_data};
        end
        3'b011: begin
            sel_tx_busy = sel_pwm_tx_busy;
            sel_pwm_rx_dval = sel_rx_dval;
            sel_pwm_rx_data = {8'd0, sel_rx_data};
        end
        3'b100: begin
            sel_tx_busy = sel_dac_tx_busy;
            sel_dac_rx_dval = sel_rx_dval;
            sel_dac_rx_data = {8'd0, sel_rx_data};
        end
    endcase
end

endmodule