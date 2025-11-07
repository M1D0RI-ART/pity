module Top(
    input      CLK_IN,
    output reg LED,
    inout      usb_dxp_io,
    inout      usb_dxn_io,
    input      usb_rxdp_i,
    input      usb_rxdn_i,
    output     usb_pullup_en_o,
    inout      usb_term_dp_io,
    inout      usb_term_dn_io,
    // SPI interface

    
    //PWM
    output [7:0] pwmout,  //PWM输出引脚
    //
    
    //uart串口接受信号
    input        uart_rx,//板子接口，与上位机相连
    //AD9767 DDS
    output WT0,
    output WT1,
    output clk0,
    output clk1,
    output [13:0] out0,
    output [13:0] out1,
    //frq
    input   test_signal_clk,// 被测数字信号输入
    // 新增：ADC相关端口
    input  [11:0] adc_data,      // ADC 12位数据输入
    output        dco_clk,
    output        dco_clk2,

    //综合的协议输出引脚
    output protocol_clk,
    output protocol_data,
    input      spi_miso,
    output     spi_cs_n,

    output     uart_tx_adc_com,   //adc串行输出的信号

    output      tmds_clk_p,
    output      tmds_clk_n,
    output wire [2:0]  tmds_data_p,
    output wire [2:0]  tmds_data_n
);

    wire     I2C_SCL;      // I2C时钟线
    wire     uart_clk_bit;//UART时钟线
    wire     spi_sclk;     //SPI时钟线

    wire     I2C_SDA;   // I2C数据线
    wire     uart_txd;  //I2C数据线
    wire     spi_mosi;  //SPI数据线
 


localparam ENDPT_UART_CONFIG = 4'd0;

wire [1:0]  PHY_XCVRSELECT      ;//PHY 收发器选择信号，由设备控制器输出，控制 PHY 选择高速 / 全速 / 低速收发模式。
wire        PHY_TERMSELECT      ;//PHY 终端选择信号，控制 PHY 是否启用终端匹配电阻，适配不同 USB 速率的阻抗要求
wire [1:0]  PHY_OPMODE          ;//PHY 工作模式信号，控制 PHY 处于正常工作、测试、低功耗等不同模式。
wire [1:0]  PHY_LINESTATE       ;//PHY 线路状态信号，反馈 USB D+、D - 线的电平状态（如空闲、差分 1、差分 0），供设备控制器判断总线状态。
wire        PHY_TXVALID         ;//PHY 发送有效信号，设备控制器向 PHY 发送数据时，此信号为 1 表示发送数据有效
wire        PHY_TXREADY         ;//PHY 发送就绪信号，PHY 模块准备好接收设备控制器的发送数据时，此信号为 1。
wire        PHY_RXVALID         ;//PHY 接收有效信号，PHY 接收到有效 USB 数据时，此信号为 1，通知设备控制器读取数据。
wire        PHY_RXACTIVE        ;//PHY 接收活跃信号，PHY 正在接收 USB 数据时，此信号为 1。
wire        PHY_RXERROR         ;//PHY 接收错误信号，PHY 接收数据时检测到错误（如 CRC 错误），此信号为 1。
wire [7:0]  PHY_DATAIN          ;//PHY 接收数据总线，PHY 将接收到的 USB 数据通过此总线传输给设备控制器。
wire [7:0]  PHY_DATAOUT         ;//PHY 发送数据总线，设备控制器将待发送的 USB 数据通过此总线传输给 PHY。
wire        PHY_CLKOUT          ;
wire [15:0] DESCROM_RADDR       ;//描述符 ROM 读取地址，设备控制器向描述符模块请求读取描述符时，通过此地址指定读取位置。
wire [ 7:0] DESC_INDEX          ;//描述符索引，用于选择读取不同类型的描述符（如设备描述符、配置描述符）。
wire [ 7:0] DESC_TYPE           ;//描述符类型，指示当前读取的描述符类型（如设备描述符类型、接口描述符类型）。
wire [ 7:0] DESCROM_RDAT        ;//描述符 ROM 读取数据，描述符模块根据DESCROM_RADDR输出对应地址的描述符数据。
wire [15:0] DESC_DEV_ADDR       ;
wire [15:0] DESC_DEV_LEN        ;//设备描述符的起始地址和长度，指示设备描述符在描述符 ROM 中的存储位置和字节数。
wire [15:0] DESC_QUAL_ADDR      ;
wire [15:0] DESC_QUAL_LEN       ;//设备限定描述符的起始地址和长度，用于高速设备向主机报告全速模式下的配置。
wire [15:0] DESC_FSCFG_ADDR     ;
wire [15:0] DESC_FSCFG_LEN      ;//全速配置描述符的起始地址和长度，存储设备在全速模式下的配置信息（如端点配置）。
wire [15:0] DESC_HSCFG_ADDR     ;
wire [15:0] DESC_HSCFG_LEN      ;//高速配置描述符的起始地址和长度，存储设备在高速模式下的配置信息。
wire [15:0] DESC_OSCFG_ADDR     ;//操作系统特定配置描述符的起始地址，用于适配特定操作系统的扩展配置。
wire [15:0] DESC_HIDRPT_ADDR    ;
wire [15:0] DESC_HIDRPT_LEN     ;//HID 报告描述符的起始地址和长度，此处未使用（本设计为 USB 转 UART，非 HID 设备）。
wire [15:0] DESC_BOS_ADDR       ;
wire [15:0] DESC_BOS_LEN        ;//BOS（Binary Object Store）描述符的起始地址和长度，此处未使用。
wire [15:0] DESC_STRLANG_ADDR   ;//字符串语言描述符的起始地址，存储设备支持的语言代码（如英语、中文）。
wire [15:0] DESC_STRVENDOR_ADDR ;
wire [15:0] DESC_STRVENDOR_LEN  ;//厂商字符串描述符的起始地址和长度，存储厂商名称（如 “XXX Company”）。
wire [15:0] DESC_STRPRODUCT_ADDR;
wire [15:0] DESC_STRPRODUCT_LEN ;//产品字符串描述符的起始地址和长度，存储产品名称（如 “USB to UART Adapter”）。
wire [15:0] DESC_STRSERIAL_ADDR ;
wire [15:0] DESC_STRSERIAL_LEN  ;//序列号字符串描述符的起始地址和长度，存储设备唯一序列号。
wire        DESCROM_HAVE_STRINGS;//	描述符 ROM 是否包含字符串描述符的指示信号，为 1 时表示包含字符串描述符。
wire        RESET;
reg  [7:0]  rst_cnt;
wire [7:0]  usb_txdat;           //USB 发送数据总线，根据endpt_sel选择传输端点 0 的配置数据（endpt0_dat）或端点 2 的 UART 数据（ep_usb_txdat）。
wire [11:0] usb_txdat_len;       //USB 发送数据长度，指示usb_txdat上待发送数据的字节数，对应端点 0 配置数据长度或端点 2 UART 数据长度。
wire        usb_txcork;          //USB 发送阻塞信号，为 1 时阻止 USB 发送数据，用于控制数据发送节奏（如 FIFO 空时阻塞发送）。
wire        usb_txpop;           //USB 发送数据弹出信号，设备控制器每读取一个 FIFO 数据，此信号为 1，通知 FIFO 弹出下一个数据。
wire        usb_txact;           //USB 发送活跃信号，为 1 时表示 USB 正在发送数据。
wire [7:0]  usb_rxdat;           //USB 接收数据总线，设备控制器将 PHY 接收到的 USB 数据通过此总线传输给 FIFO。                                  1
wire        usb_rxval;           //USB 接收数据有效信号，为 1 时表示usb_rxdat上的数据有效，FIFO 可读取。
wire        usb_rxpktval;        //USB 接收数据包有效信号，为 1 时表示当前接收的 USB 数据包完整且有效。
wire        usb_rxact;           //USB 接收活跃信号，为 1 时表示 USB 正在接收数据。
wire        usb_rxrdy;           //USB 接收就绪信号，为 1 时表示 FIFO 已准备好接收 USB 数据，通知设备控制器传输数据。
wire [3:0]  endpt_sel;           //端点选择信号，指示当前正在处理的 USB 端点编号（如端点 0、端点 2）。
wire        rx_fifo_wren;        //接收 FIFO 写入使能信号，为 1 时向接收 FIFO 写入 USB 接收的数据。
wire        rx_fifo_empty;       //接收 FIFO 空信号，为 1 时表示接收 FIFO 中无数据可读取。
reg         rx_fifo_rden;        //接收 FIFO 读取使能信号，为 1 时读取接收 FIFO 中的一个数据。
wire [7:0]  rx_fifo_data;        //接收 FIFO 读取数据总线，读取接收 FIFO 中的数据。
wire        rx_fifo_dval;        //接收 FIFO 数据有效信号，为 1 时表示rx_fifo_data上的数据有效。
reg         rx_fifo_dval_d0;     //rx_fifo_dval的延迟一拍信号，用于边沿检测。
wire        rx_fifo_dval_rise;   //rx_fifo_dval的上升沿信号，检测到上升沿时表示接收 FIFO 有新数据写入。
wire [9:0]  tx_fifo_wnum;        //发送 FIFO 写入数据计数，指示发送 FIFO 中已写入的数据量。
wire        tx_fifo_empty;       //发送 FIFO 空信号，为 1 时表示发送 FIFO 中无数据可发送。
wire [7:0]  tx_fifo_rdat;        //发送 FIFO 读取数据总线，读取发送 FIFO 中的数据。
wire        tx_fifo_rd;          //发送 FIFO 读取使能信号，为 1 时读取发送 FIFO 中的一个数据。
wire        setup_active;        //USB Setup 请求活跃信号，为 1 时表示设备正在接收或处理 USB 主机发送的 Setup 请求（如枚举配置请求）。
wire        setup_val;           //Setup 请求数据有效信号，为 1 时表示setup_data总线上的 Setup 请求数据有效。
wire [7:0]  setup_data;          //Setup 请求数据总线，传输 USB Setup 请求的具体数据（如请求类型、请求码、参数等）。
wire        endpt0_send;         //端点 0 发送使能信号，为 1 时指示设备控制器通过端点 0 向 USB 主机发送配置响应数据。
wire [7:0]  endpt0_dat;          //端点 0 发送数据总线，传输 UART 配置模块生成的响应数据（如配置确认信息）。
wire        pll_locked;          //PLL 模块输出的 “锁定” 信号，为 1 时表示 PLL 时钟稳定，为 0 时表示时钟未稳定。
wire        uart_en;             //UART 使能信号，为 1 时 UART 模块开始工作，为 0 时 UART 模块禁用。
wire [31:0] uart_dte_rate;       //UART 波特率配置信号，由usb_uart_config模块输出，设置 UART 的传输速率（如 9600bps、115200bps）。
wire [7:0]  uart_char_format;    //UART 停止位配置信号，设置 UART 的停止位数量（如 1 位停止位、2 位停止位）。
wire [7:0]  uart_parity_type;    //UART 校验位配置信号，设置 UART 的校验类型（如无校验、奇校验、偶校验）。
wire [7:0]  uart_data_bits;      //UART 数据位配置信号，设置 UART 的数据位长度（如 8 位数据位、7 位数据位）。
wire [11:0] uart_config_txdat_len; //UART 配置响应数据长度，指示端点 0 向 USB 主机返回的 UART 配置响应数据的字节数。
wire [15:0] uart_tx_data     ;    //UART 发送数据总线，将 USB FIFO 传来的ep2_rx_data（8 位）扩展为 16 位后传输给 UART。
wire        uart_tx_data_val;    //UART 发送数据有效信号，为 1 时表示uart_tx_data上的数据有效，UART 开始发送。
wire        uart_tx_busy    ;    //UART 发送忙信号，为 1 时表示 UART 正在发送数据，暂时无法接收新的发送数据。
wire [15:0] uart_rx_data    ;    //UART 接收数据总线，UART 将接收到的串行数据转换为并行数据后，通过此总线传输给 USB FIFO。
wire        uart_rx_data_val;    //UART 接收数据有效信号，为 1 时表示uart_rx_data上的数据有效，通知 FIFO 读取数据。
reg  [31:0] led_cnt;             //LED 计数寄存器，在PHY_CLKOUT时钟下递增，计数到31'd60000000-1时（约 1 秒，因PHY_CLKOUT通常为 60MHz），触发LED翻转，实现 LED1 秒闪烁一次。
wire        uart_rts;            //UART 请求发送信号（RTS），用于 UART 硬件流控，为 0 时表示本设备准备好接收数据。
wire        uart_cts;            //UART 清除发送信号（CTS），用于 UART 硬件流控，此处固定为 0，表示外部设备始终准备好接收。
            //UART 发送串行信号（TXD），UART 将并行数据转换为串行数据后通过此引脚发送。
wire        uart_rxd;            //UART 接收串行信号（RXD），此处接为uart_txd（自环测试），实际应用中应接外部 UART 设备的 TXD。
wire        ep_usb_rxrdy;        //端点 USB 接收就绪信号，由 FIFO 输出，反馈给设备控制器当前端点 FIFO 是否可接收数据。
wire        ep_usb_txcork;       //端点 USB 发送阻塞信号，由 FIFO 输出，当端点 FIFO 空时，此信号为 1，阻塞 USB 发送。
wire [11:0] ep_usb_txlen;        //端点 USB 发送数据长度，由 FIFO 输出，指示端点 FIFO 中待发送数据的字节数。
wire [7:0]  ep_usb_txdat;        //端点 USB 发送数据总线，由 FIFO 输出，传输端点 FIFO 中缓存的 UART 接收数据。
wire        ep2_rx_dval;         //端点 2 接收数据有效信号，FIFO 向 UART 输出数据时，此信号为 1，表示ep2_rx_data有效。
wire [7:0]  ep2_rx_data;         //端点 2 接收数据总线，FIFO 将 USB 接收的 data 通过此总线传输给 UART。
wire [7:0]  inf_alter_i;         //接口交替设置输入信号，根据inf_sel_o选择当前接口（接口 0 / 接口 1）的交替配置值。
wire [7:0]  inf_alter_o;         //接口交替设置输出信号，由设备控制器输出，指示当前接口需要配置的交替值。
wire [7:0]  inf_sel_o;           //接口选择信号，由设备控制器输出，指示当前正在配置的接口编号（接口 0 / 接口 1）。
wire        inf_set_o;           //接口设置使能信号，由设备控制器输出，为 1 时将inf_alter_o的值写入当前接口的interfaceX_alter寄存器。
reg  [7:0]  interface0_alter;    //接口 0 的交替配置寄存器，存储接口 0 的当前交替配置值，用于接口功能切换。
reg  [7:0]  interface1_alter;    //接口 1 的交替配置寄存器，存储接口 1 的当前交替配置值，功能与interface0_alter类似。



wire        tx_busy;
wire        spi_tx_busy;
wire        spi_tx_data_val;
wire [15:0] spi_tx_data;
//==============================================================
    
    parameter DATA_WIDTH = 8;
    wire [DATA_WIDTH-1:0] rx_data;
    wire                  Rx_Done;



uart3 uart3_inst(
		.Clk(PHY_CLKOUT),
		.Rst_n(!RESET),
		.rx(uart_rx),
		.baud_set(3'd6),
		
		.data(rx_data),
		.rx_done(Rx_Done),
		.uart_state()
	);

//==============================================================
//======SPI Master

// For testing, you can connect MISO to MOSI for loopback
// assign spi_miso = spi_mosi;

spi #(
    .CLK_FREQ(30'd60000000)
) u_SPI_MASTER (
    .CLK          (PHY_CLKOUT      ),
    .RST          (RESET           ),
    // SPI Configuration
    .SPI_CLK_DIV  (32'd60          ),  // 1MHz SPI clock (60MHz/60)
    .SPI_MODE     (2'b00           ),  // Mode 0: CPOL=0, CPHA=0
    .SPI_DATA_BITS(8'd8            ),  // 8-bit data
    // User data interface
    .TX_DATA      (spi_tx_data     ),
    .TX_DATA_VAL  (spi_tx_data_val ),
    .TX_BUSY      (spi_tx_busy     ),
    .RX_DATA      (                ),  // Not used for one-way transfer
    .RX_DATA_VAL  (                ),  // Not used for one-way transfer
    // SPI interface pins
    .SPI_SCLK     (spi_sclk        ),
    .SPI_MOSI     (spi_mosi        ),
    .SPI_MISO     (spi_miso        ),
    .SPI_CS_N     (spi_cs_n        )
);
//==============================================================
//IIC
wire        i2c_tx_busy;      // I2C忙信号
wire        i2c_tx_data_val;  // I2C数据有效信号
wire [15:0] i2c_tx_data;      // I2C发送数据

I2C_MASTER #(
    .CLK_FREQ(60000000),  // 60MHz系统时钟
    .I2C_FREQ(100000)     // 100kHz I2C时钟
) u_I2C_MASTER (
    .CLK        (PHY_CLKOUT),
    .RST        (RESET),
    .TX_DATA    (i2c_tx_data),
    .TX_DATA_VAL(i2c_tx_data_val),
    .TX_BUSY    (i2c_tx_busy),
    .SCL        (I2C_SCL),
    .SDA        (I2C_SDA)
);

//==============================================================
// PWM

//====== PWM 内部信号定义
wire        pwm_tx_busy;       // PWM忙信号
wire        pwm_tx_data_val;   // PWM数据有效信号
wire [15:0] pwm_tx_data;       // PWM发送数据（16位）
wire [31:0] pwm_trans_data;    // PWM转换后的32位数据
wire [31:0] pwm_trans_data2;    // 顺序转换后的数据，与pwmout相连
wire        pwm_trans_data_val;// PWM 32位数据有效信号

pwmcom #(
    .CLK_FREQ(30'd60000000)    // 系统时钟频率 60MHz
) u_pwmcom (
    .CLK           (PHY_CLKOUT        ),  // 系统时钟
    .RST           (RESET             ),  // 复位信号
    // 与selector的接口信号
    .TX_DATA       (pwm_tx_data       ),  // 来自selector的16位数据
    .TX_DATA_VAL   (pwm_tx_data_val   ),  // 数据有效信号
    .TX_BUSY       (pwm_tx_busy       ),  // 忙信号
    // 32位数据输出接口
    .TRANS_DATA    (pwm_trans_data    ),  // 32位输出数据
    .TRANS_DATA_VAL(pwm_trans_data_val)   // 数据输出有效信号
);


pwm_data_convert u_pwm_data_convert (
        .in_data  (pwm_trans_data),
        .out_data (pwm_trans_data2)
    );

pwm_out #(
    .CLK_FREQ(60000000)          // 系统时钟频率 60MHz
) u_pwm_out (
    .clk      (PHY_CLKOUT            ),  // 系统时钟
    .frq      (pwm_trans_data2[23:0]  ),  // PWM频率值(Hz) - 取32位数据的低24位
    .xinxi    (pwm_trans_data2[31:24] ),  // 高3位:通道号(0-7), 低5位:占空比级数(0-20)
    .data_val (pwm_trans_data_val    ),  // 数据有效信号
    .pout     (pwmout                )   // 8通道PWM输出（连接到TOP模块的输出端口）
);




//==============================================================
//DAC
wire        dac_tx_busy;       // DAC忙信号
wire        dac_tx_data_val;   // DAC数据有效信号
wire [15:0] dac_tx_data;       // DAC发送数据（16位）
wire [47:0] dac_trans_data;    // DAC转换后的48位数据
wire [47:0] dac_trans_data2;    // DAC转换后的48位数据  //经过转换顺序的48位数据，直接与下级AD9767相连

wire        dac_trans_data_val;// DAC 32位数据有效信号

wire [11:0] Pword;
wire [31:0] Fword;
wire chch;
wire[2:0]wave_sel;

daccom #(
    .CLK_FREQ(30'd60000000)    // 系统时钟频率 60MHz
) u_daccom (
    .CLK           (PHY_CLKOUT        ),  // 系统时钟
    .RST           (RESET             ),  // 复位信号
    // 与selector的接口信号
    .TX_DATA       (dac_tx_data       ),  // 来自selector的16位数据
    .TX_DATA_VAL   (dac_tx_data_val   ),  // 数据有效信号
    .TX_BUSY       (dac_tx_busy       ),  // 忙信号
    // 48位数据输出接口
    .TRANS_DATA    (dac_trans_data    ),  // 48位输出数据
    .TRANS_DATA_VAL(dac_trans_data_val)   // 数据输出有效信号
);

    dac_data_convert u_dac_data_convert (
        .in_data  (dac_trans_data),
        .out_data (dac_trans_data2)
    );

dac_data_controller u_dac_data_controller (
    .clk            (PHY_CLKOUT),        // 输入: 60MHz系统时钟
    .data           (dac_trans_data2),           // 输入: [48:0] 编码数据
    .data_val       (dac_trans_data_val),          // 输入: 数据有效信号(单周期脉冲)
    
    .ch             (chch),        // 输出: 通道选择 (0或1)
    .wave_mode      (wave_sel),       // 输出: [2:0] 波形模式
    .phase          (Pword),     // 输出: [11:0] 相位控制字
    .frq            (Fword)       // 输出: [31:0] 频率控制字
);
//==============================================================
//AD9767  DDS

wire clk_125M;
wire locked;

Gowin_PLL_125M Gowin_PLL_125M_inst(
    .lock(locked), //output lock
    .clkout0(clk_125M), //output clkout0
    .clkin(CLK_IN), //input clkin
    .reset(RESET) //input reset
);


AD9767 AD9767_inst (
    // 时钟和复位
    .clk_50M    (CLK_IN),        // 输入: 50MHz系统时钟
    .rst_n      (!RESET),          // 输入: 复位信号
    
    // 控制信号
    .ch         (chch),        // 输入: 通道选择
    .Pw         (Pword),         // 输入: [11:0] 相位字
    .Fw         (Fword),          // 输入: [31:0] 频率字
    .M_sel      (wave_sel),        // 输入: [2:0] 模式选择
    
    // DAC接口信号
    .WT0        (WT0),           // 输出: 通道0写使能
    .WT1        (WT1),           // 输出: 通道1写使能
    .clk0       (clk0),           // 输出: 通道0时钟(125MHz)
    .clk1       (clk1),           // 输出: 通道1时钟(125MHz)
    .out0       (out0),          // 输出: [13:0] 通道0数据
    .out1       (out1)           // 输出: [13:0] 通道1数据
);



wire fclk_480M;
//==============================================================
wire CLK24M;

    Gowin_PLL_24 Gowin_PLL_24(
        .clkout0(CLK24M), //output clkout0
        .clkin(CLK_IN) //input clkin
    );

    Gowin_PLL Gowin_PLL(
        .lock(pll_locked), //output lock
        .clkout0(fclk_480M), //output clkout0
        .clkout1(PHY_CLKOUT), //output clkout1
        .clkin(CLK24M) //input clkin
    );
assign RESET = ~pll_locked;
//==============================================================
//======

always@(posedge PHY_CLKOUT or posedge RESET) begin
    if (RESET) begin
        led_cnt <= 31'd0;
    end
    else if (led_cnt < 31'd60000000 - 1) begin
        led_cnt <= led_cnt + 1'd1;
    end
    else begin
        led_cnt <= 31'd0;
    end
end

always @ (posedge PHY_CLKOUT or posedge RESET)
begin
    if (RESET)
        LED <= 1'b0;
    else if (led_cnt == 31'd60000000 - 1)
        LED <= ~LED;
    else
        LED <= LED;
end

//==============================================================
//======SYSTEM_CONTRLLER
    wire [2:0] mode_protocol;
    wire [1:0] adc_or_celiang;

uart3_system_controller   uart3_system_controller
(
     .data_control    (rx_data              )
    ,.mode_sel        (mode_protocol        )
    ,.adc_or_celiang  (adc_or_celiang       )
);




//==============================================================
//======SELECTOR

//assign uart_tx_data_2 = uart_tx_data_1;

selector selector
(
     .s_clk           (PHY_CLKOUT          )
    ,.rst             (RESET               )
    ,.sel             (mode_protocol       )
 
    ,.sel_tx_busy     (tx_busy             )
    ,.sel_rx_dval     (ep2_rx_dval         )
    ,.sel_rx_data     (ep2_rx_data         )

    ,.sel_uart_tx_busy(uart_tx_busy        )
    ,.sel_uart_rx_dval(uart_tx_data_val    )
    ,.sel_uart_rx_data(uart_tx_data        )
    
    ,.sel_spi_tx_busy (spi_tx_busy         )
    ,.sel_spi_rx_dval (spi_tx_data_val     )
    ,.sel_spi_rx_data (spi_tx_data         )
    
    ,.sel_i2c_tx_busy (i2c_tx_busy         )
    ,.sel_i2c_rx_dval (i2c_tx_data_val     )
    ,.sel_i2c_rx_data (i2c_tx_data         )
    
    ,.sel_pwm_tx_busy (pwm_tx_busy         )
    ,.sel_pwm_rx_dval (pwm_tx_data_val     )
    ,.sel_pwm_rx_data (pwm_tx_data         )

    ,.sel_dac_tx_busy (dac_tx_busy         )
    ,.sel_dac_rx_dval (dac_tx_data_val     )
    ,.sel_dac_rx_data (dac_tx_data         )

);





//==============================================================
//======UART
//assign uart_rxd = uart_txd;//回环被删除
assign uart_cts = 1'b0;
//assign uart_tx_data     = {8'd0,ep2_rx_data};      ///////////
//assign uart_tx_data_val = ep2_rx_dval;             //////////
UART  #(
    .CLK_FREQ     (30'd60000000)  // set system clock frequency in Hz
)u_UART
(
     .CLK        (PHY_CLKOUT          )// clock
    ,.RST        (RESET               )// reset
    ,.UART_TXD   (uart_txd            )
    ,.BIT_CLK    (uart_clk_bit        )
    ,.UART_RXD   (uart_rxd            )//
    ,.UART_RTS   (uart_rts            )// when UART_RTS = 0, UART This Device Ready to receive.
    ,.UART_CTS   (uart_cts            )// when UART_CTS = 0, UART Opposite Device Ready to receive.
    ,.BAUD_RATE  (uart_dte_rate       )
    ,.PARITY_BIT (uart_parity_type    )
    ,.STOP_BIT   (uart_char_format    )
    ,.DATA_BITS  (uart_data_bits      )
    ,.TX_DATA    (uart_tx_data        ) //
    ,.TX_DATA_VAL(uart_tx_data_val    ) // when TX_DATA_VAL = 1, data on TX_DATA will be transmit, DATA_SEND can set to 1 only when BUSY = 0
    ,.TX_BUSY    (uart_tx_busy        ) // when BUSY = 1 transiever is busy, you must not set DATA_SEND to 1
    ,.RX_DATA    (uart_rx_data        ) //
    ,.RX_DATA_VAL(uart_rx_data_val    ) //
);

//==============================================================
//======FIFO
assign usb_rxrdy     = ep_usb_rxrdy;
assign usb_txcork    = (endpt_sel ==ENDPT_UART_CONFIG) ? 1'b0 : ep_usb_txcork;
assign usb_txdat     = (endpt_sel==ENDPT_UART_CONFIG) ? endpt0_dat : ep_usb_txdat;
assign usb_txdat_len = (endpt_sel ==ENDPT_UART_CONFIG) ? uart_config_txdat_len : ep_usb_txlen;

usb_fifo usb_fifo
(
     .i_clk         (PHY_CLKOUT   )//clock
    ,.i_reset       (usb_busreset )//reset
    ,.i_usb_endpt   (endpt_sel    )
    ,.i_usb_rxact   (usb_rxact    )
    ,.i_usb_rxval   (usb_rxval    )
    ,.i_usb_rxpktval(usb_rxpktval )
    ,.i_usb_rxdat   (usb_rxdat    )
    ,.o_usb_rxrdy   (ep_usb_rxrdy )
    ,.i_usb_txact   (usb_txact    )
    ,.i_usb_txpop   (usb_txpop    )
    ,.i_usb_txpktfin(usb_txpktfin )
    ,.o_usb_txcork  (ep_usb_txcork)
    ,.o_usb_txlen   (ep_usb_txlen )
    ,.o_usb_txdat   (ep_usb_txdat )
    //Endpoint 2
    ,.i_ep2_tx_clk  (PHY_CLKOUT       )
    ,.i_ep2_tx_max  (12'd64           )
    ,.i_ep2_tx_dval (uart_rx_data_val )
    ,.i_ep2_tx_data (uart_rx_data[7:0])
    ,.i_ep2_rx_clk  (PHY_CLKOUT       )
    ,.i_ep2_rx_rdy  (!tx_busy         )  //
    ,.o_ep2_rx_dval (ep2_rx_dval      )
    ,.o_ep2_rx_data (ep2_rx_data      )
);
//==============================================================
//======Interface Setting
assign inf_alter_i = (inf_sel_o == 0) ? interface0_alter :
                     (inf_sel_o == 1) ? interface1_alter : 8'd0;
always@(posedge PHY_CLKOUT, posedge RESET   ) begin
    if (RESET) begin
        interface0_alter <= 'd0;
        interface1_alter <= 'd0;
    end
    else begin
        if (inf_set_o) begin
            if (inf_sel_o == 0) begin
                interface0_alter <= inf_alter_o;
            end
            else if (inf_sel_o == 1) begin
                interface1_alter <= inf_alter_o;
            end
        end
    end
end
//==============================================================
//======Device Controller
USB_Device_Controller_Top u_usb_device_controller_top (
     .clk_i                 (PHY_CLKOUT          )
    ,.reset_i               (RESET               )
    ,.usbrst_o              (usb_busreset        )
    ,.highspeed_o           (usb_highspeed       )
    ,.suspend_o             (usb_suspend         )
    ,.online_o              (usb_online          )
    ,.txdat_i               (usb_txdat           )
    ,.txval_i               (endpt0_send&(endpt_sel==ENDPT_UART_CONFIG))
    ,.txdat_len_i           (usb_txdat_len       )
    ,.txcork_i              (usb_txcork          )
    ,.txiso_pid_i           (4'b0011             )
    ,.txpop_o               (usb_txpop           )
    ,.txact_o               (usb_txact           )
    ,.txpktfin_o            (usb_txpktfin        )
    ,.rxdat_o               (usb_rxdat           )
    ,.rxval_o               (usb_rxval           )
    ,.rxact_o               (usb_rxact           )
    ,.rxrdy_i               (usb_rxrdy           )
    ,.rxpktval_o            (usb_rxpktval        )
    ,.setup_o               (setup_active        )
    ,.endpt_o               (endpt_sel           )
    ,.sof_o                 (usb_sof             )
    ,.inf_alter_i           (inf_alter_i         )
    ,.inf_alter_o           (inf_alter_o         )
    ,.inf_sel_o             (inf_sel_o           )
    ,.inf_set_o             (inf_set_o           )
    ,.descrom_rdata_i       (DESCROM_RDAT        )
    ,.descrom_raddr_o       (DESCROM_RADDR       )
    ,.desc_index_o          (DESC_INDEX          )
    ,.desc_type_o           (DESC_TYPE           )
    ,.desc_dev_addr_i       (DESC_DEV_ADDR       )
    ,.desc_dev_len_i        (DESC_DEV_LEN        )
    ,.desc_qual_addr_i      (DESC_QUAL_ADDR      )
    ,.desc_qual_len_i       (DESC_QUAL_LEN       )
    ,.desc_fscfg_addr_i     (DESC_FSCFG_ADDR     )
    ,.desc_fscfg_len_i      (DESC_FSCFG_LEN      )
    ,.desc_hscfg_addr_i     (DESC_HSCFG_ADDR     )
    ,.desc_hscfg_len_i      (DESC_HSCFG_LEN      )
    ,.desc_oscfg_addr_i     (DESC_OSCFG_ADDR     )
    ,.desc_hidrpt_addr_i    (16'd0               )//DESC_HIDRPT_ADDR
    ,.desc_hidrpt_len_i     (16'd0               )//DESC_HIDRPT_LEN
    ,.desc_bos_addr_i       (16'd0               )//DESC_BOS_ADDR
    ,.desc_bos_len_i        (16'd0               )//DESC_BOS_LEN
    ,.desc_strlang_addr_i   (DESC_STRLANG_ADDR   )
    ,.desc_strvendor_addr_i (DESC_STRVENDOR_ADDR )
    ,.desc_strvendor_len_i  (DESC_STRVENDOR_LEN  )
    ,.desc_strproduct_addr_i(DESC_STRPRODUCT_ADDR)
    ,.desc_strproduct_len_i (DESC_STRPRODUCT_LEN )
    ,.desc_strserial_addr_i (DESC_STRSERIAL_ADDR )
    ,.desc_strserial_len_i  (DESC_STRSERIAL_LEN  )
    ,.desc_have_strings_i   (DESCROM_HAVE_STRINGS)
    
    ,.utmi_dataout_o        (PHY_DATAOUT       )
    ,.utmi_txvalid_o        (PHY_TXVALID       )
    ,.utmi_txready_i        (PHY_TXREADY       )
    ,.utmi_datain_i         (PHY_DATAIN        )
    ,.utmi_rxactive_i       (PHY_RXACTIVE      )
    ,.utmi_rxvalid_i        (PHY_RXVALID       )
    ,.utmi_rxerror_i        (PHY_RXERROR       )
    ,.utmi_linestate_i      (PHY_LINESTATE     )
    ,.utmi_opmode_o         (PHY_OPMODE        )
    ,.utmi_xcvrselect_o     (PHY_XCVRSELECT    )
    ,.utmi_termselect_o     (PHY_TERMSELECT    )
    ,.utmi_reset_o          (PHY_RESET         )
);

//==============================================================
//======USB Device descriptor Demo
usb_desc
#(

     .VENDORID    (16'h33AA)
    ,.PRODUCTID   (16'h0000)
    ,.VERSIONBCD  (16'h0100)
    ,.HSSUPPORT   (1       )
    ,.SELFPOWERED (1       )
)
u_usb_desc (
     .CLK                    (PHY_CLKOUT          )
    ,.RESET                  (RESET               )
    ,.i_pid                  (16'd0               )
    ,.i_vid                  (16'd0               )
    ,.i_descrom_raddr        (DESCROM_RADDR       )
    ,.o_descrom_rdat         (DESCROM_RDAT        )
    ,.o_desc_dev_addr        (DESC_DEV_ADDR       )
    ,.o_desc_dev_len         (DESC_DEV_LEN        )
    ,.o_desc_qual_addr       (DESC_QUAL_ADDR      )
    ,.o_desc_qual_len        (DESC_QUAL_LEN       )
    ,.o_desc_fscfg_addr      (DESC_FSCFG_ADDR     )
    ,.o_desc_fscfg_len       (DESC_FSCFG_LEN      )
    ,.o_desc_hscfg_addr      (DESC_HSCFG_ADDR     )
    ,.o_desc_hscfg_len       (DESC_HSCFG_LEN      )
    ,.o_desc_oscfg_addr      (DESC_OSCFG_ADDR     )
    ,.o_desc_strlang_addr    (DESC_STRLANG_ADDR   )
    ,.o_desc_strvendor_addr  (DESC_STRVENDOR_ADDR )
    ,.o_desc_strvendor_len   (DESC_STRVENDOR_LEN  )
    ,.o_desc_strproduct_addr (DESC_STRPRODUCT_ADDR)
    ,.o_desc_strproduct_len  (DESC_STRPRODUCT_LEN )
    ,.o_desc_strserial_addr  (DESC_STRSERIAL_ADDR )
    ,.o_desc_strserial_len   (DESC_STRSERIAL_LEN  )
    ,.o_descrom_have_strings (DESCROM_HAVE_STRINGS)
);

//==============================================================
//======USB SoftPHY
USB2_0_SoftPHY_Top u_USB_SoftPHY_Top
(
     .clk_i            (PHY_CLKOUT     )
    ,.rst_i            (PHY_RESET      )
    ,.fclk_i           (fclk_480M      )
    ,.pll_locked_i     (pll_locked     )
    ,.utmi_data_out_i  (PHY_DATAOUT    )
    ,.utmi_txvalid_i   (PHY_TXVALID    )
    ,.utmi_op_mode_i   (PHY_OPMODE     )
    ,.utmi_xcvrselect_i(PHY_XCVRSELECT )
    ,.utmi_termselect_i(PHY_TERMSELECT )
    ,.utmi_data_in_o   (PHY_DATAIN     )
    ,.utmi_txready_o   (PHY_TXREADY    )
    ,.utmi_rxvalid_o   (PHY_RXVALID    )
    ,.utmi_rxactive_o  (PHY_RXACTIVE   )
    ,.utmi_rxerror_o   (PHY_RXERROR    )
    ,.utmi_linestate_o (PHY_LINESTATE  )
    ,.usb_dxp_io       (usb_dxp_io     )
    ,.usb_dxn_io       (usb_dxn_io     )
    ,.usb_rxdp_i       (usb_rxdp_i     )
    ,.usb_rxdn_i       (usb_rxdn_i     )
    ,.usb_pullup_en_o  (usb_pullup_en_o)
    ,.usb_term_dp_io   (usb_term_dp_io )
    ,.usb_term_dn_io   (usb_term_dn_io )
);

//==============================================================
//======UART_config
usb_uart_config u_usb_uart_config
(
     .PHY_CLKOUT         (PHY_CLKOUT           )
    ,.RESET_IN           (usb_busreset         )
    ,.setup_active       (setup_active         )
    ,.endpt_sel          (endpt_sel            )
    ,.usb_rxval          (usb_rxval            )
    ,.usb_rxact          (usb_rxact            )
    ,.usb_rxdat          (usb_rxdat            )
    ,.usb_txact          (usb_txact            )
    ,.usb_txpop          (usb_txpop            )
    ,.usb_txdat_len_o    (uart_config_txdat_len)
    ,.endpt0_dat_o       (endpt0_dat           )
    ,.endpt0_send_o      (endpt0_send          )
    ,.uart1_en_o         (uart_en              )
    ,.uart1_BAUD_RATE_o  (uart_dte_rate        )
    ,.uart1_PARITY_BIT_o (uart_parity_type     )
    ,.uart1_STOP_BIT_o   (uart_char_format     )
    ,.uart1_DATA_BITS_o  (uart_data_bits       )

);
defparam u_usb_uart_config.ENDPT_UART_CONFIG = ENDPT_UART_CONFIG;



//==============================================================

//数字信号频率占空比测量（优化版 - 只传输计数器值）

// 测量数据 - 改为计数器值
wire [31:0] measured_fs_cnt;      // 基准时钟计数
wire [31:0] measured_fx_cnt;      // 被测信号计数
wire [31:0] measured_high_cnt;    // 高电平计数

// 虚拟UART输出
wire        virtual_uart_txd;

//assign uart_rxd = virtual_uart_txd;  // 
wire    frq_valid;


ceshi #(
    .CLK_FS(26'd60_000_000),
    .GATE_TIME(16'd100)
) u_ceshi (
    .clk_fs(PHY_CLKOUT),
    .rst_n(!RESET),
    .clk_fx(test_signal_clk),
    .fs_cnt_out(measured_fs_cnt),      // 输出基准时钟计数
    .fx_cnt_out(measured_fx_cnt),      // 输出被测信号计数
    .high_cnt_out(measured_high_cnt),  // 输出高电平计数
    .data_valid(frq_valid)
);


freq_duty_to_uart_rx #(
    .CLK_FREQ(60_000_000),      // 系统时钟
    .BAUD_RATE(115200),         // 必须与UART配置匹配
    .SEND_INTERVAL(60_000_000)  // 每秒发送一次
) u_freq_duty_to_uart_rx (
    .clk(PHY_CLKOUT),
    .rst(RESET),
    .fs_cnt(measured_fs_cnt),          // 传输基准时钟计数
    .fx_cnt(measured_fx_cnt),          // 传输被测信号计数
    .high_cnt(measured_high_cnt),      // 传输高电平计数
    .uart_rxd_out(virtual_uart_txd),   // 输出到UART RXD
    .data_valid(frq_valid)
);
//assign uart_tx_adc_com = virtual_uart_txd;
//==============================================================
//ADC采集数据给上位机
// FIFO控制相关信号
wire        fifo_we_ctrl;        // FIFO写使能控制信号
//wire adc_dco;
wire uart_tx_adc;

// FIFO控制模块实例化
// 检测UART3数据从其他值变为0x08，或在0x08和0x09之间切换时触发FIFO采集
fifo_crtl u_FIFO_CTRL (
    .clk            (PHY_CLKOUT     ),  // 系统时钟60MHz
    .rst_n          (!RESET         ),  // 复位信号（低有效）
    .uart_data      (rx_data        ),  // UART3并行输出数据8位
    .uart_rx_done   (Rx_Done        ),  // UART3接收完成标志
    .adc_we_orig    (1'b1           ),  // ADC原始写使能（固定为1表示持续采集）
    .fifo_we        (fifo_we_ctrl   )   // FIFO写使能输出，控制FIFO何时写入
);

// 如果top_adc模块还没有实例化，添加以下代码：
// 注意：需要先在TOP模块端口列表中添加ADC相关端口

wire clk_wjb;
Gowin_PLL_wjb your_instance_name(
        .clkout0(clk_wjb), //output clkout0
        .clkin(CLK_IN) //input clkin
    );

top_adc #(
    .CLK_HZ (50_000_000),  // 60MHz系统时钟
    .BAUD   (115200    )   // 115200波特率
) u_top_adc (
    .clk_in     (clk_wjb         ),  // 系统时钟
    .dco        (dco_clk        ),  // ADC数据时钟
    .adc_d      (adc_data       ),  // ADC数据（需要在TOP端口中定义）
    .uart_rx_i  (uart_rx       ),  // UART接收
    .uart_tx    (uart_tx_adc_com),  // UART发送到上位机（需要在TOP端口中定义）                //uart_tx_adc    uart_tx_adc_com
    .led        (led_adc        ), // LED指示（需要在TOP端口中定义）
    .fifo_we_ctrl(fifo_we_ctrl  )   // FIFO写使能控制信号
);

//==============================================================
//二选一回传
which which (
    .adc_or_celiang  (2'b01                ),
    .frq             (virtual_uart_txd     ),
    .adc             (uart_tx_adc          ),
    .uart_rxd        (uart_rxd             )                    //uart_rxd
);
//==============================================================
//引脚复用选择
select_protocol select_protocol_inst (
    .mode_sel      (mode_protocol),      // 输入 [2:0] 模式选择
    .I2C_SCL       (I2C_SCL),       // 输入 I2C时钟线
    .uart_clk_bit  (uart_clk_bit),  // 输入 UART时钟线
    .spi_sclk      (spi_sclk),      // 输入 SPI时钟线
    .I2C_SDA       (I2C_SDA),       // 输入 I2C数据线
    .uart_txd      (uart_txd),      // 输入 UART数据线
    .spi_mosi      (spi_mosi),      // 输入 SPI数据线
    .clk_m         (protocol_clk),         // 输出 主时钟
    .data_m        (protocol_data)         // 输出 主数据
);



hdmi_color hdmi_color(
    .clk_in   (CLK_IN),
    .dco    (dco_clk2),
    .adc_d  (adc_data),
    .tmds_clk_p (tmds_clk_p),
    .tmds_clk_n (tmds_clk_n),
    .tmds_data_p(tmds_data_p),
    .tmds_data_n(tmds_data_n)
);


endmodule

