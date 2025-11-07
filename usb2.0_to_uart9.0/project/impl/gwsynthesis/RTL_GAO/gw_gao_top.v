module gw_gao(
    \u_top_adc/rd ,
    \u_top_adc/uart_rx_i ,
    \u_top_adc/rx_d[7] ,
    \u_top_adc/rx_d[6] ,
    \u_top_adc/rx_d[5] ,
    \u_top_adc/rx_d[4] ,
    \u_top_adc/rx_d[3] ,
    \u_top_adc/rx_d[2] ,
    \u_top_adc/rx_d[1] ,
    \u_top_adc/rx_d[0] ,
    \u_top_adc/tx_d[7] ,
    \u_top_adc/tx_d[6] ,
    \u_top_adc/tx_d[5] ,
    \u_top_adc/tx_d[4] ,
    \u_top_adc/tx_d[3] ,
    \u_top_adc/tx_d[2] ,
    \u_top_adc/tx_d[1] ,
    \u_top_adc/tx_d[0] ,
    uart_tx_adc_com,
    PHY_CLKOUT,
    tms_pad_i,
    tck_pad_i,
    tdi_pad_i,
    tdo_pad_o
);

input \u_top_adc/rd ;
input \u_top_adc/uart_rx_i ;
input \u_top_adc/rx_d[7] ;
input \u_top_adc/rx_d[6] ;
input \u_top_adc/rx_d[5] ;
input \u_top_adc/rx_d[4] ;
input \u_top_adc/rx_d[3] ;
input \u_top_adc/rx_d[2] ;
input \u_top_adc/rx_d[1] ;
input \u_top_adc/rx_d[0] ;
input \u_top_adc/tx_d[7] ;
input \u_top_adc/tx_d[6] ;
input \u_top_adc/tx_d[5] ;
input \u_top_adc/tx_d[4] ;
input \u_top_adc/tx_d[3] ;
input \u_top_adc/tx_d[2] ;
input \u_top_adc/tx_d[1] ;
input \u_top_adc/tx_d[0] ;
input uart_tx_adc_com;
input PHY_CLKOUT;
input tms_pad_i;
input tck_pad_i;
input tdi_pad_i;
output tdo_pad_o;

wire \u_top_adc/rd ;
wire \u_top_adc/uart_rx_i ;
wire \u_top_adc/rx_d[7] ;
wire \u_top_adc/rx_d[6] ;
wire \u_top_adc/rx_d[5] ;
wire \u_top_adc/rx_d[4] ;
wire \u_top_adc/rx_d[3] ;
wire \u_top_adc/rx_d[2] ;
wire \u_top_adc/rx_d[1] ;
wire \u_top_adc/rx_d[0] ;
wire \u_top_adc/tx_d[7] ;
wire \u_top_adc/tx_d[6] ;
wire \u_top_adc/tx_d[5] ;
wire \u_top_adc/tx_d[4] ;
wire \u_top_adc/tx_d[3] ;
wire \u_top_adc/tx_d[2] ;
wire \u_top_adc/tx_d[1] ;
wire \u_top_adc/tx_d[0] ;
wire uart_tx_adc_com;
wire PHY_CLKOUT;
wire tms_pad_i;
wire tck_pad_i;
wire tdi_pad_i;
wire tdo_pad_o;
wire tms_i_c;
wire tck_i_c;
wire tdi_i_c;
wire tdo_o_c;
wire [9:0] control0;
wire gao_jtag_tck;
wire gao_jtag_reset;
wire run_test_idle_er1;
wire run_test_idle_er2;
wire shift_dr_capture_dr;
wire update_dr;
wire pause_dr;
wire enable_er1;
wire enable_er2;
wire gao_jtag_tdi;
wire tdo_er1;

IBUF tms_ibuf (
    .I(tms_pad_i),
    .O(tms_i_c)
);

IBUF tck_ibuf (
    .I(tck_pad_i),
    .O(tck_i_c)
);

IBUF tdi_ibuf (
    .I(tdi_pad_i),
    .O(tdi_i_c)
);

OBUF tdo_obuf (
    .I(tdo_o_c),
    .O(tdo_pad_o)
);

GW_JTAG  u_gw_jtag(
    .tms_pad_i(tms_i_c),
    .tck_pad_i(tck_i_c),
    .tdi_pad_i(tdi_i_c),
    .tdo_pad_o(tdo_o_c),
    .tck_o(gao_jtag_tck),
    .test_logic_reset_o(gao_jtag_reset),
    .run_test_idle_er1_o(run_test_idle_er1),
    .run_test_idle_er2_o(run_test_idle_er2),
    .shift_dr_capture_dr_o(shift_dr_capture_dr),
    .update_dr_o(update_dr),
    .pause_dr_o(pause_dr),
    .enable_er1_o(enable_er1),
    .enable_er2_o(enable_er2),
    .tdi_o(gao_jtag_tdi),
    .tdo_er1_i(tdo_er1),
    .tdo_er2_i(1'b0)
);

gw_con_top  u_icon_top(
    .tck_i(gao_jtag_tck),
    .tdi_i(gao_jtag_tdi),
    .tdo_o(tdo_er1),
    .rst_i(gao_jtag_reset),
    .control0(control0[9:0]),
    .enable_i(enable_er1),
    .shift_dr_capture_dr_i(shift_dr_capture_dr),
    .update_dr_i(update_dr)
);

ao_top_0  u_la0_top(
    .control(control0[9:0]),
    .trig0_i(\u_top_adc/rd ),
    .data_i({\u_top_adc/rd ,\u_top_adc/uart_rx_i ,\u_top_adc/rx_d[7] ,\u_top_adc/rx_d[6] ,\u_top_adc/rx_d[5] ,\u_top_adc/rx_d[4] ,\u_top_adc/rx_d[3] ,\u_top_adc/rx_d[2] ,\u_top_adc/rx_d[1] ,\u_top_adc/rx_d[0] ,\u_top_adc/tx_d[7] ,\u_top_adc/tx_d[6] ,\u_top_adc/tx_d[5] ,\u_top_adc/tx_d[4] ,\u_top_adc/tx_d[3] ,\u_top_adc/tx_d[2] ,\u_top_adc/tx_d[1] ,\u_top_adc/tx_d[0] ,uart_tx_adc_com}),
    .clk_i(PHY_CLKOUT)
);

endmodule
