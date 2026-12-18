`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: my house
// Engineer: Ayoub
// 
// Create Date: 12/06/2026 10:18:43 AM
// Design Name: 
// Module Name: reciver
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:

/*this reciver will recive 8 bit in a serial manner and convert them 
into one parallel block, 0 as start bit, 1 as stop bit.
no parity bit, when recive is compelete o_rx_dv will be set high
for one clock cycle, bud rate = 115200, i_clock = 100MHz
dv-> data valed*/

//////////////////////////////////////////////////////////////////////////////////

/*
   clks per bit = i_clk / bud rate = 868
   if negative edge detected in the data stream count 868 / 2 
   then sample if zero,reset counter and 
   count 868 then start sampling data...
*/
//Impelemented using FSM
module reciver #(parameter clks_per_bit = 868)(
    i_clk, i_reciver_bit, o_rx_dv ,o_recived_byte
);
input i_clk,i_reciver_bit;
output  o_rx_dv;
output [7:0] o_recived_byte;

//states
parameter idle = 0;
parameter rx_start_bit = 1;
parameter rx_data_bits = 2;
parameter rx_stop_bit = 3;
parameter cleanup = 4;

//regesters
reg [9:0] r_clk_count = 0;
reg [2:0] r_bit_index = 0;
reg [7:0] r_rx_byte = 0;
reg r_rx_dv = 0;
reg [2:0] r_sm_main = 0;

always@(posedge i_clk) begin
    
    case(r_sm_main)
        idle:
     begin
            r_rx_dv<=0;
            r_clk_count<=0;
            r_bit_index<=0;
            
            if(i_reciver_bit == 0)//start bit detected
            r_sm_main<= rx_start_bit;
            else r_sm_main<=idle;
    end
    rx_start_bit:
       begin
       if(r_clk_count == (clks_per_bit-1)/2)
        begin 
            if(i_reciver_bit==0)
                begin
                    r_clk_count<=0;
                    r_sm_main<= rx_data_bits;
                    end
           else 
                r_sm_main<=idle;
                end
                    else 
                         begin
                     r_clk_count<= r_clk_count+1;
                     r_sm_main<= rx_start_bit;
                                end
                                    end
    rx_data_bits:
         begin
             if(r_clk_count < (clks_per_bit-1))
                begin
                    r_clk_count <= r_clk_count+1;
                    r_sm_main <= rx_data_bits;
                        end
                  else begin       
                    r_clk_count <=0;
                    r_rx_byte[r_bit_index] <= i_reciver_bit;
                    if(r_bit_index < 7) begin
                        r_bit_index <= r_bit_index+1;
                        r_sm_main <= rx_data_bits;
                         end 
                            else begin
                            r_bit_index<=0;
                            r_sm_main <= rx_stop_bit;
                            end
                                end
                                    end
        rx_stop_bit:
            begin
                if(r_clk_count < (clks_per_bit-1))begin
                r_clk_count <= r_clk_count+1;
                r_sm_main <= rx_stop_bit;
               end
                else begin
                r_rx_dv <= 1;
                r_clk_count<=0;
                r_sm_main <= cleanup;
                end
                     end                     
     cleanup:
     begin
        r_sm_main<=idle;
        r_rx_dv<=0;
        end
        default:
        r_sm_main<=idle;
        endcase
end

assign o_recived_byte = r_rx_byte;
assign o_rx_dv = r_rx_dv;

endmodule
