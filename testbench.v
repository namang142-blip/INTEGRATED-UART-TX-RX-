`timescale 1ns/1ps

module testbench;
  localparam CLK_PER_BIT=8192;       // Use a small CLK_PER_BIT for fast, readable simulation waveforms
  localparam BIT_PERIOD= CLK_PER_BIT*10;
    
  //inputs
  reg clk,rst;
  reg tx_start;
  reg [7:0] tx_data;
  reg parity_enable;
  reg parity_type;
  reg stop_bits;
  
  //outputs
  wire tx_busy;
  wire tx_done;
  wire [7:0] rx_data;
  wire rx_done;
  wire parity_error;
  wire frame_error;
  wire serial_out;
  
  uart_top #(
    .CLK_PER_BIT(CLK_PER_BIT)
  )dut(
    .clk(clk),
    .rst(rst),
    .tx_start(tx_start),
    .tx_data(tx_data),
    .tx_busy(tx_busy),
    .tx_done(tx_done),
    .parity_enable(parity_enable),
    .parity_type(parity_type),
    .stop_bits(stop_bits),
    .rx_data(rx_data),
    .rx_done(rx_done),
    .parity_error(parity_error),
    .frame_error(frame_error),
    .serial_out(serial_out)
  );
  always #5 clk=~clk;
  
   initial begin
     clk=0;
    rst=1;
    tx_start=0;
    tx_data=8'h00;
    parity_enable=0;
    parity_type=0;
    stop_bits=0;
    
   // $dumpfile("dump.vcd");
   // $dumpvars(0,testbench);
    
     //$monitor("baud_counter=%b",baud_counter);
  
    repeat(3)@(posedge clk);
    rst=0;
    repeat(3)@(posedge clk);
    
    //TEST->1.(No parity, 1 stop bits).....
    @(negedge clk);
    tx_start=1'b1;
    tx_data=8'hA5;
    parity_enable=1'b0;
    parity_type=1'b0;
    stop_bits=1'b0;
    
    @(negedge clk);
    tx_start=1'b0;  
    
    wait(rx_done==1);   // wait for RX to finish recieve the byte...
    #1;
    if(rx_data==8'hA5 && !parity_error && !frame_error)
      $display("PASS: TEST->1, send=0xA5, RECEIVED=0x%h",rx_data);
    else 
      $display("FAIL: TEST->1, send=0xA5, Got=0x%h with p_err=%b f_err=%b",rx_data,parity_error,frame_error);
    
    wait(tx_busy==0);
    repeat(5)@(posedge clk);
    
    //TEST->2.(Even Parity+ 2 stop bits)...
    @(negedge clk);
    tx_start=1'b1;
    tx_data=8'h3C;
    parity_type=1'b0;
    parity_enable=1'b1;
    stop_bits=1'b1;
    
    @(negedge clk);
    tx_start=1'b0;
    
    wait(rx_done==1'b1);
    #1;
    if(rx_data==8'h3C && !frame_error && !parity_error)
      $display("PASS ->TEST;-2, send=0x3C, recieved=0x%h",rx_data);
    else
      $display("FAIL->TEST:-2, send=0x3C, recieved=0x%h with p_err=%b f_err=%b",rx_data,parity_error,frame_error);
    
    wait(tx_busy==0);
    repeat(5)@(posedge clk);
    
    //TEST-3(odd parity + 1 stop bit with data=0x55)
    @(negedge clk);
    tx_start=1;
    tx_data=8'h55;
    parity_enable=1'b1;
    parity_type=1'b1;
    stop_bits=1'b0;
    
    @(negedge clk);
    tx_start=1'b0;
    
    wait(rx_done==1);
    #1;
    if(rx_data==8'h55 && !frame_error && !parity_error)
      $display("PASS ->TEST:-3,send=0x55, recieved=0x%h",rx_data);
    else 
      $display("FAIL ->TEST:-3,send=0x55, recived=0x%h with p_err=%b f_err=%b",rx_data,parity_error,frame_error);
    
    wait(tx_busy==0);
    repeat(5)@(posedge clk);
    
    //TEST:-4 back to back consecutive bytes (0x00 then 0xFF)
    @(negedge clk);
    tx_start=1'b1;
    tx_data=8'h00;
    parity_enable=1'b0;
    stop_bits=1'b0;
    
    @(negedge clk);
    tx_start=1'b0;
    
    wait(rx_done==1);
    #1;
    if(rx_data==8'h00 && !frame_error && !parity_error)
      $display("PASS -> TEST:-4, send=0x00 , recieved=0x%h",rx_data);
    else
      $display("FAIL -> TEST:-4, send=0x00, recieved=0x%h",rx_data);
    
    wait(tx_busy==0);
    
    //send 0xFF immediately after 0x00..
    @(negedge clk);
    tx_start=1'b1;
    tx_data=8'hFF;
    
    @(negedge clk);
    tx_start=1'b0;
    
    wait(rx_done==1'b1);
    #1;
    if(rx_data==8'hFF && !frame_error && !parity_error)
      $display("PASS: TEST:-4, send=0xFF, recieved=0x%h",rx_data);
    else
      $display("FAIL: TEST:-4,send=0xFF, recieved=0x%h",rx_data);
    
    repeat(5)@(posedge clk);
    
    //TEST-5(corner case:- TRY TO OVERWRITE MID TRANSMISSION, when tx_busy==1)
    @(negedge clk);
    tx_start=1'b1;
    tx_data=8'hCC;
    @(negedge clk);
    tx_start=1'b0;
    
    repeat(10)@(posedge clk);
    @(negedge clk);
    tx_start=1'b1;
    tx_data=8'h99;
    @(negedge clk);
    tx_start=1'b0;
    
    wait(rx_done==1);
    #1;
    if(rx_data==8'hCC && !frame_error && !parity_error)
      $display("PASS, CORNER CASE, send=0xCC got=0x%h",rx_data);
    else
      $display("FAIL, CORNER CASE, send=0xcc, got=0x%h",rx_data);
    
    wait(tx_busy==0);
    $display("SIMULATION FINISHED");
    $finish;
  end
endmodule
    
    
     
    
    
    
    
    
    
    
    
  
  
  
  
