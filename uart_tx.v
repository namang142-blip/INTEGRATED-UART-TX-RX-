`timescale 1ns/1ps
module UART_TX #(
  parameter CLK_PER_BIT=5208
)(
  input clk,rst,tx_start,parity_type,parity_enable,stop_bits,
  input [7:0] tx_data,
  output reg tx,
  output reg busy,
  output reg done
);
  parameter IDLE =3'b000,
  			START=3'b001,
  			DATA=3'b010,
  			PARITY=3'b011,
  			STOP=3'b100;
  
  reg parity_bit;
  reg [1:0] stop_counter;
  reg [2:0] current_state,next_state;
    reg [$clog2(CLK_PER_BIT)-1:0] baud_counter;    // baud counter size acc to CLK_PER_BIT..
  reg [2:0] bit_counter;
  reg [7:0] tx_data_reg;
  
  reg parity_enable_reg,parity_type_reg,stop_bits_reg;
  
  always@(posedge clk or posedge rst)begin
    if(rst)begin
      current_state<=IDLE;
      stop_counter<=0;
      parity_bit<=0;
      baud_counter<=0;
      bit_counter<=0;
      tx_data_reg<=0;
      parity_enable_reg<=0;
      parity_type_reg<=0;
      stop_bits_reg<=0;
        
     
    end
    else begin
      current_state<=next_state;
      
      case(current_state)
        
        IDLE:begin
          baud_counter<=0;
          bit_counter<=0;
          stop_counter<=0;
          
          if(tx_start)begin
            tx_data_reg<= tx_data;
            parity_type_reg<=parity_type;          
            parity_enable_reg<=parity_enable;   // parity_enable_reg and parity_type_reg are updated using non-blocking assignments. Their new values are available only after this always block finishes, so during this clock cycle we use the input signals.                                                                      
            stop_bits_reg<=stop_bits;
            
            
            if(parity_enable)begin    // here we use old parity_enb and parity_type instead of new register bcoz as it all use NBA, hence the register will have old values which isnt updated,bcoz its also NBA, both will update at same clock cycle...
              
              if(parity_type==1'b0)   
              parity_bit<=^tx_data;
            else
              parity_bit<=~^tx_data;
          end
            else 
              parity_bit<=1'b0;
        end
        end
        
        START:begin
          if(baud_counter < CLK_PER_BIT-1)
            baud_counter<=baud_counter+1;
          else
            baud_counter<=0;
        end

        DATA:begin
          if(baud_counter < CLK_PER_BIT-1)begin
            baud_counter<=baud_counter+1;
          end
          else begin
            baud_counter <=0;
            if(bit_counter<7)
              bit_counter <=bit_counter +1;
            else
              bit_counter <=0;
          end
        end
        
        PARITY:begin
          if(baud_counter < CLK_PER_BIT-1)
            baud_counter<=baud_counter+1;
          else
            baud_counter<=0;
        end
            
        
        STOP:begin
        
          if(baud_counter<CLK_PER_BIT-1)
            baud_counter<=baud_counter+1;
          else begin
            baud_counter<=0;
            
            if(stop_bits_reg)begin
              if(stop_counter<1)
                stop_counter<=stop_counter+1;
              else
                stop_counter<=0;
            end
          end
        end
      endcase
    end
    end
  
  always@(*)begin
    next_state=current_state;
    case(current_state)
      
      IDLE:begin
        if(tx_start)
          next_state=START;
        else
          next_state=IDLE;
      end
      
      START:begin
        if(baud_counter==CLK_PER_BIT-1)
          next_state=DATA;
        else
          next_state=START;
      end
      
      DATA:begin
        if(baud_counter == CLK_PER_BIT-1 && bit_counter==7) begin
          if(parity_enable_reg)
          next_state=PARITY;
        else
          next_state=STOP;
      end
        else begin
          next_state=DATA;
        end
      end
      
      PARITY:begin
        if(baud_counter==CLK_PER_BIT-1)
          next_state=STOP;
        else
          next_state=PARITY;
      end
      
      STOP:begin
        if(baud_counter == CLK_PER_BIT-1)begin
          
          if(stop_bits_reg==0)
          next_state=IDLE;
        
          else begin 
          if(stop_counter==1)
            next_state=IDLE;
          else
          next_state=STOP;
        end
          
        end
        
      end
      default: begin
        next_state=IDLE;
      end
    endcase
  end
  
  
  always@(*)begin
    tx=1'b1;
    busy=1'b0;
    done=1'b0;
    
    case(current_state)
      
      IDLE:begin
        tx=1'b1;
        busy=1'b0;
        done=1'b0;
      end
      
      START:begin
        tx=1'b0;
        busy=1'b1;
        done=1'b0;
      end
      
      DATA:begin
        tx=tx_data_reg[bit_counter];
        busy=1'b1;
        done=1'b0;
      end
      
      PARITY:begin
        tx=parity_bit;
        busy=1'b1;
        done=1'b0;
      end
      
      STOP:begin
        tx=1'b1;
        busy=1'b1;
        
        if(baud_counter==CLK_PER_BIT-1)begin
          
          if(stop_bits_reg==1'b0)
            done=1'b1;
          
          else begin
            if(stop_counter==1)
              done=1'b1;
      end
        end
      end
     
    endcase
  end
endmodule
