onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate /tb/u_sie/utmi_txvalid_r
add wave -noupdate /tb/u_sie/utmi_txvalid_o
add wave -noupdate /tb/u_sie/utmi_txready_i
add wave -noupdate /tb/u_sie/utmi_data_o
add wave -noupdate /tb/u_Top/u_usb_device_controller_top/utmi_rxvalid_i
add wave -noupdate /tb/u_Top/u_usb_device_controller_top/utmi_rxerror_i
add wave -noupdate /tb/u_Top/u_usb_device_controller_top/utmi_rxactive_i
add wave -noupdate /tb/u_Top/u_usb_device_controller_top/utmi_datain_i
add wave -noupdate /tb/u_Top/u_USB_SoftPHY_Top/fclk_i
add wave -noupdate /tb/u_Top/u_USB_SoftPHY_Top/clk_i
add wave -noupdate /tb/u_Top/u_USB_SoftPHY_Top/usb_rxdp_i
add wave -noupdate /tb/u_Top/u_USB_SoftPHY_Top/usb_rxdn_i
add wave -noupdate /tb/u_USB_SoftPHY_Top/utmi_txvalid_i
add wave -noupdate /tb/u_USB_SoftPHY_Top/utmi_txready_o
add wave -noupdate /tb/u_USB_SoftPHY_Top/utmi_data_out_i
add wave -noupdate /tb/u_USB_SoftPHY_Top/utmi_termselect_i
add wave -noupdate /tb/u_USB_SoftPHY_Top/utmi_rxvalid_o
add wave -noupdate /tb/u_USB_SoftPHY_Top/utmi_rxactive_o
add wave -noupdate /tb/u_USB_SoftPHY_Top/usb_dxp_io
add wave -noupdate /tb/u_USB_SoftPHY_Top/usb_dxn_io
add wave -noupdate /tb/u_Top/u_USB_SoftPHY_Top/utmi_rxvalid_o
add wave -noupdate /tb/u_Top/u_USB_SoftPHY_Top/utmi_rxerror_o
add wave -noupdate /tb/u_Top/u_USB_SoftPHY_Top/utmi_rxactive_o
add wave -noupdate /tb/u_Top/u_USB_SoftPHY_Top/utmi_data_in_o
add wave -noupdate /tb/u_Top/PHY_RESET
add wave -noupdate /tb/u_sie/status_timeout_q
add wave -noupdate /tb/u_sie/state_q
add wave -noupdate -radix unsigned /tb/u_sie/last_tx_time_q
add wave -noupdate -radix unsigned /tb/u_sie/RX_TIMEOUT
add wave -noupdate /tb/u_sie/wait_resp_q
add wave -noupdate /tb/tx_pop
add wave -noupdate /tb/token_pid
add wave -noupdate /tb/token_ep
add wave -noupdate /tb/token_dev
add wave -noupdate /tb/u_sie/resp_expected_i
add wave -noupdate /tb/u_sie/utmi_txvalid_o
add wave -noupdate /tb/u_sie/utmi_data_o
add wave -noupdate /tb/u_sie/utmi_txready_i
add wave -noupdate /tb/u_sie/utmi_txvalid_o
add wave -noupdate /tb/u_sie/utmi_data_o
add wave -noupdate /tb/tx_pop
add wave -noupdate /tb/tx_data
add wave -noupdate /tb/usb_rxdp_i
add wave -noupdate /tb/usb_rxdn_i
add wave -noupdate /tb/usb_dxp_io
add wave -noupdate /tb/usb_dxn_io
add wave -noupdate /tb/u_Top/PHY_RXVALID
add wave -noupdate /tb/u_Top/PHY_RXACTIVE
add wave -noupdate -radix hexadecimal /tb/u_Top/PHY_DATAIN
add wave -noupdate /tb/u_sie/utmi_txvalid_o
add wave -noupdate /tb/u_sie/utmi_txready_i
add wave -noupdate /tb/u_sie/utmi_data_o
add wave -noupdate /tb/tx_pop
add wave -noupdate -radix unsigned /tb/i
add wave -noupdate /tb/clk_60
add wave -noupdate /tb/rx_data
add wave -noupdate /tb/rx_push
add wave -noupdate /tb/rx_done
add wave -noupdate /tb/u_USB_SoftPHY_Top/utmi_txvalid_i
add wave -noupdate /tb/u_USB_SoftPHY_Top/utmi_txready_o
add wave -noupdate /tb/u_USB_SoftPHY_Top/utmi_data_out_i
add wave -noupdate /tb/host_utmi_data_out
add wave -noupdate /tb/host_utmi_data_in
add wave -noupdate /tb/u_Top/PHY_TXVALID
add wave -noupdate /tb/u_Top/PHY_TXREADY
add wave -noupdate /tb/u_Top/PHY_TERMSELECT
add wave -noupdate /tb/u_Top/PHY_RXVALID
add wave -noupdate /tb/u_Top/PHY_RXERROR
add wave -noupdate /tb/u_Top/PHY_RXACTIVE
add wave -noupdate /tb/u_Top/PHY_DATAOUT
add wave -noupdate /tb/u_Top/PHY_DATAIN
add wave -noupdate /tb/u_Top/u_usb_device_controller_top/utmi_txvalid_o
add wave -noupdate /tb/u_Top/u_usb_device_controller_top/utmi_txready_i
add wave -noupdate /tb/u_Top/u_usb_device_controller_top/utmi_rxvalid_i
add wave -noupdate /tb/u_Top/u_usb_device_controller_top/utmi_rxactive_i
add wave -noupdate /tb/u_Top/u_usb_device_controller_top/utmi_dataout_o
add wave -noupdate /tb/u_Top/u_usb_device_controller_top/utmi_datain_i
add wave -noupdate /tb/u_Top/u_usb_uart_config/endpt0_send
add wave -noupdate /tb/u_Top/u_usb_uart_config/stage
add wave -noupdate /tb/u_Top/u_usb_uart_config/s_req_type
add wave -noupdate /tb/u_Top/u_usb_uart_config/s_req_code
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {4574060788 ps} 0}
quietly wave cursor active 1
configure wave -namecolwidth 636
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 0
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1
configure wave -griddelta 40
configure wave -timeline 0
configure wave -timelineunits ns
update
WaveRestoreZoom {4572792108 ps} {4577374892 ps}
