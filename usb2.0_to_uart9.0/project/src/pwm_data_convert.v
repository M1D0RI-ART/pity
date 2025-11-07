module pwm_data_convert (
    input [31:0] in_data,
    output [31:0] out_data
);

    // 将32位数据按字节倒序
    // 输入: Byte3 Byte2 Byte1 Byte0
    // 输出: Byte0 Byte1 Byte2 Byte3
    
    assign out_data = {in_data[7:0],    // Byte0
                       in_data[15:8],   // Byte1
                       in_data[23:16],  // Byte2
                       in_data[31:24]}; // Byte3
    
endmodule