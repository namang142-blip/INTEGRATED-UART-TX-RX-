`timescale 1ns/1ps

module uart_top #(
  parameter CLK_PER_BIT=5208
)(
  input clk,rst,
  //tx interface
  input tx_start, 
  input [7:0] tx_data,
  output tx_busy,tx_done,
  //shared config
  input parity_enable,parity_type,stop_bits,
  //rx interface
  output [7:0] rx_data,
  output rx_done,
  output parity_error,
  output frame_error,
  //optional debug probe for serial line...
  output serial_out
);
  wire serial_wire;   //wire connecting TX and RX...
  
  assign serial_out=serial_wire;
  
  UART_TX #(                      // TX instance
    .CLK_PER_BIT(CLK_PER_BIT)
  )u_tx(
    .clk(clk),
    .rst(rst),
    .tx_start(tx_start),
    .parity_type(parity_type),
    .parity_enable(parity_enable),
    .stop_bits(stop_bits),
    .tx_data(tx_data),
    .tx(serial_wire),
    .busy(tx_busy),
    .done(tx_done)
  );
  
  UART_RX #(                  //RX instance
    .CLK_PER_BIT(CLK_PER_BIT)
  )u_rx(
    .clk(clk),
    .rst(rst),
    .rx(serial_wire),
    .parity_enable(parity_enable),
    .parity_type(parity_type),
    .stop_bits(stop_bits),
    .rx_data(rx_data),
    .rx_done(rx_done),
    .parity_error(parity_error),
    .frame_error(frame_error)
  );
endmodule 
