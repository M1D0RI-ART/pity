module uart3_system_controller (   //接受电脑控制端口的串口数据，选择当前什么模式
    input [7:0] data_control,   

    output reg [2:0] mode_sel,

    output reg [1:0] adc_or_celiang  // 01celiang    02adc
);
always@(*) begin
    // 默认值
    mode_sel = 3'b000;
    case(data_control)
        8'd0: begin  //串口
            mode_sel = 3'b000;
        end
        8'd1: begin  //spi
            mode_sel = 3'b001;
        end
        8'd2: begin //I2C
            mode_sel = 3'b010;
        end
        8'd3: begin  //PWM
            mode_sel = 3'b011;
        end
        8'd4: begin  //DAC
            mode_sel = 3'b100;
        end
        8'd5: begin
            mode_sel = 3'b000;//数字信号测量，需要回归串口。
            adc_or_celiang<=1'd1;
        end
        8'd7: begin
            mode_sel = 3'b000;//ADC信号回传，需要回归串口。
            adc_or_celiang<=2'd2;
        end
        8'd8: begin
            mode_sel = 3'b000;//ADC信号回传，需要回归串口。
            adc_or_celiang<=2'd2;
        end
        8'd9: begin
            mode_sel = 3'b000;//ADC信号回传，需要回归串口。
            adc_or_celiang<=2'd2;
        end
        8'h41:begin    
                        ;///////
        end
        8'h10:begin
                        ;///////
        end
    endcase
end



    
endmodule