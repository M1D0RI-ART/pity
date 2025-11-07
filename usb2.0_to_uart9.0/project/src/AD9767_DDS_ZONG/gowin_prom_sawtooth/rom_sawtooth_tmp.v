//Copyright (C)2014-2023 Gowin Semiconductor Corporation.
//All rights reserved.
//File Title: Template file for instantiation
//Tool Version: V1.9.9 (64-bit)
//Part Number: GW5A-LV25UG324ES
//Device: GW5A-25
//Device Version: A
//Created Time: Tue Nov  4 12:01:37 2025

//Change the instance name and port connections to the signal names
//--------Copy here to design--------

    rom_sawtooth your_instance_name(
        .dout(dout_o), //output [13:0] dout
        .clk(clk_i), //input clk
        .oce(oce_i), //input oce
        .ce(ce_i), //input ce
        .reset(reset_i), //input reset
        .ad(ad_i) //input [8:0] ad
    );

//--------Copy end-------------------
