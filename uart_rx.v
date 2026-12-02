`timescale 1ns/1ps

module UART_RX #(
  parameter integer CLK_PER_BIT=5208
)(
  input clk,rst,
  input rx,                            //serial input from transmiter..                
  input parity_enable,
  input parity_type,                   //0=EVEN , 1= ODD.....     
  input stop_bits,                     // 0=1 stop bit , 1=2 stop bits...
  output reg [7:0] rx_data,            // hold the byte...
  output reg rx_done,
  output reg parity_error,
  output reg frame_error
);
  localparam [2:0] IDLE=3'b000,
                   START=3'b001,
                   DATA=3'b010,
                   PARITY=3'b011,
                   STOP=3'b100,
     			   WAIT_HIGH=3'b101;
    
  
  reg [2:0] current_state,next_state;
  reg [$clog2(CLK_PER_BIT)-1:0] baud_counter;
  reg [2:0] bit_counter;
  
  reg parity_enable_reg;
  reg parity_type_reg;
  reg stop_bits_reg;
  
  reg stop_count;                     // 0=1-stop bit , 1=2 stop bits...
  
  reg rx_meta;        //synchronizers...
  reg rx_sync;
  
  
  wire expected_parity;               //used to calculate parity bit...
  
  assign expected_parity=parity_type_reg ? ~^rx_data : ^rx_data;
  
  always@(posedge clk or posedge rst)begin
    if(rst)begin
      current_state<=IDLE;
      baud_counter<=0;
      bit_counter<=0;
      
      parity_enable_reg<=0;
      parity_type_reg<=0;
      stop_bits_reg<=0;
      stop_count<=0;
      
      rx_meta<=1'b1;
      rx_sync<=1'b1;
      
      rx_data<=0;
      rx_done<=0;
      parity_error<=0;
      frame_error<=0;
    end
    else begin
      rx_done<=1'b0;    //reset 
      current_state<=next_state;
      
      rx_meta<=rx;              //synchronizer logic block..
      rx_sync<=rx_meta;
      
      case(current_state)
        
        IDLE:begin
          baud_counter<=0;   //clear counters
          bit_counter<=0;
          stop_count<=0;
           
        end
        
        START:begin
          if(baud_counter==(CLK_PER_BIT/2)-1)begin
            baud_counter<=0;
            
            if(rx_sync==1'b0)begin
              parity_enable_reg<=parity_enable;
              parity_type_reg<=parity_type;
              stop_bits_reg<=stop_bits;
              
              rx_data<=8'b0;
              parity_error<=1'b0;
              frame_error<=1'b0;
              bit_counter<=0;
              stop_count<=0;
            end
           
          end
          else begin                //increment the counter until midpoint...
            baud_counter<=baud_counter+1'b1;
          end
        end
          
          DATA:begin
            if(baud_counter==CLK_PER_BIT-1)begin
              baud_counter<=0;
              
              rx_data[bit_counter]<=rx_sync;
              
              if(bit_counter!=3'd7)
                bit_counter<=bit_counter+1'b1;
            end
            else begin
              baud_counter<=baud_counter+1'b1;
            end
          end
          
          PARITY:begin
            if(baud_counter==CLK_PER_BIT-1)begin
              baud_counter<=0;
              
              if(rx_sync!=expected_parity)
                parity_error<=1'b1;
            end
            else begin
              baud_counter<=baud_counter+1;
            end
          end
          
          STOP:begin
            if(baud_counter==CLK_PER_BIT-1)begin
              baud_counter<=0;
              
              if(rx_sync==1'b0)
                frame_error<=1'b1;
              
              if(stop_bits_reg && !stop_count)begin
                stop_count<=1'b1;
              end
              else begin
                stop_count<=1'b0;
                rx_done<=1'b1;
              end
            end
            else begin
              baud_counter<=baud_counter+1'b1;
            end
          end
        
        WAIT_HIGH:begin
            baud_counter<=0;
        end
        
          default:begin
            current_state<=IDLE;
          end
      endcase
      
      
    end
  end
    
    always @(*)begin
      next_state=current_state;
      
      case(current_state)
        
        IDLE:begin
          if(rx_sync==1'b0)
            next_state=START;
        end
        
        START:begin
          if(baud_counter==(CLK_PER_BIT/2)-1)begin
            if(rx_sync==1'b0)
              next_state=DATA;
            else
              next_state=IDLE;
          end
        end
        
        DATA:begin
          if(baud_counter==CLK_PER_BIT-1)begin
            if(bit_counter==3'd7)begin
              if(parity_enable_reg)
                next_state=PARITY;
              else
                next_state=STOP;
            end
          end
        end
        
        PARITY:begin
          if(baud_counter==CLK_PER_BIT-1)begin
            next_state=STOP;
          end
        end
          
          STOP:begin
            if(baud_counter==CLK_PER_BIT-1)begin
              if(stop_bits_reg && !stop_count)
                next_state=STOP;
              else if(rx_sync==1)
                next_state=IDLE;
              else
                next_state=WAIT_HIGH;
            end
          end
        
        WAIT_HIGH:begin
          if( rx_sync==1)
            next_state=IDLE;
        end
          
          default: next_state=IDLE;
          endcase
        end
endmodule
                 
