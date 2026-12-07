`timescale 1ns/1ps

module packet_buffer_bram
(
    input              clk,
    input              rst_n,

    input      [7:0]   rx_data,
    input              rx_valid,

    output reg [7:0]   tx_data,
    output reg         tx_valid,

    output reg         overflow_error
);

parameter NUM_BUFFERS = 5;
parameter BUF_SIZE    = 64;

localparam TOTAL_MEM = NUM_BUFFERS*BUF_SIZE;

//--------------------------------------------------
// FSM STATES
//--------------------------------------------------
localparam RX_MODE    = 3'd0;
localparam TX_PRELOAD = 3'd1;
localparam TX_WAIT    = 3'd2;
localparam TX_SEND    = 3'd3;
localparam CLEAR_MODE = 3'd4;

reg [2:0] state;

integer i;

//--------------------------------------------------
// BRAM
//--------------------------------------------------

reg [7:0] bram [0:TOTAL_MEM-1];

//--------------------------------------------------
// BUFFER METADATA
//--------------------------------------------------

reg [6:0] buffer_len [0:NUM_BUFFERS-1];
reg       buffer_valid [0:NUM_BUFFERS-1];

//--------------------------------------------------
// CONTROL REGISTERS
//--------------------------------------------------


reg [2:0] current_buffer;
reg [2:0] tx_buffer;

reg [6:0] wr_ptr;
reg [6:0] tx_ptr;

reg       receiving_packet;

//--------------------------------------------------
// BRAM READ INTERFACE
//--------------------------------------------------

reg [8:0] rd_addr;
reg [7:0] rd_data;

//--------------------------------------------------
// SYNCHRONOUS BRAM READ
//--------------------------------------------------

always @(posedge clk)
begin
    rd_data <= bram[rd_addr];
end

//--------------------------------------------------
// MAIN FSM
//--------------------------------------------------

always @(posedge clk or negedge rst_n)
begin

    if(!rst_n)
    begin

        state <= RX_MODE;

        current_buffer <= 0;
        tx_buffer      <= 0;

        wr_ptr <= 0;
        tx_ptr <= 0;

        receiving_packet <= 0;

        tx_valid <= 0;
        tx_data  <= 0;

        overflow_error <= 0;

        rd_addr <= 0;

        for(i=0;i<NUM_BUFFERS;i=i+1)
        begin
            buffer_len[i]   <= 0;
            buffer_valid[i] <= 0;
        end

    end

    else
    begin

        case(state)

        //--------------------------------------------------
        // RX MODE
        //--------------------------------------------------

        RX_MODE:
        begin

            tx_valid <= 1'b0;

            if(rx_valid)
            begin

                //------------------------------------------
                // START CHARACTER '$'
                //------------------------------------------

                if(rx_data == 8'h24)
                begin

                    wr_ptr <= 0;

                    bram[current_buffer*BUF_SIZE]
                        <= 8'h24;

                    wr_ptr <= 1;

                    receiving_packet <= 1'b1;

                    overflow_error <= 1'b0;

                end

                //------------------------------------------
                // END CHARACTER '*'
                //------------------------------------------

                else if((rx_data == 8'h2A) &&
                         receiving_packet)
                begin

                    bram[current_buffer*BUF_SIZE +
                         wr_ptr] <= 8'h2A;

                    buffer_len[current_buffer]
                        <= wr_ptr + 1;

                    buffer_valid[current_buffer]
                        <= 1'b1;

                    receiving_packet <= 1'b0;

                    wr_ptr <= 0;

                    //----------------------------------
                    // LAST BUFFER FILLED
                    //----------------------------------

                    if(current_buffer ==
                       NUM_BUFFERS-1)
                    begin

                        current_buffer <= 0;

                        tx_buffer <= 0;
                        tx_ptr    <= 0;

                        state <= TX_PRELOAD;

                    end
                    else
                    begin

                        current_buffer
                        <= current_buffer + 1;

                    end

                end

                //------------------------------------------
                // NORMAL DATA
                //------------------------------------------

                else if(receiving_packet)
                begin

                    if(wr_ptr < BUF_SIZE-1)
                    begin

                        bram[current_buffer*BUF_SIZE +
                             wr_ptr] <= rx_data;

                        wr_ptr <= wr_ptr + 1;

                    end
                    else
                    begin

                        overflow_error <= 1'b1;

                        receiving_packet <= 1'b0;

                        wr_ptr <= 0;

                        buffer_valid[current_buffer]
                        <= 1'b0;

                    end

                end

            end

        end

        //--------------------------------------------------
        // TX PRELOAD
        //--------------------------------------------------

       TX_PRELOAD:
       begin

    tx_valid <= 1'b0;

    tx_ptr <= 0;

    rd_addr <= tx_buffer*BUF_SIZE;

    state <= TX_WAIT;

end
//--------------------------------------------------
// TX WAIT
//--------------------------------------------------

TX_WAIT:
begin

    tx_valid <= 1'b0;

    state <= TX_SEND;

end
        //--------------------------------------------------
        // TX SEND
        //--------------------------------------------------
TX_SEND:
begin

    tx_valid <= 1'b1;
    tx_data  <= rd_data;

   if(tx_ptr == buffer_len[tx_buffer])
    begin

        tx_ptr <= 0;

        if(tx_buffer == NUM_BUFFERS-1)
        begin
            tx_buffer <= 0;
            state <= CLEAR_MODE;
        end
        else
        begin
            tx_buffer <= tx_buffer + 1;
            state <= TX_PRELOAD;
        end

    end
    else
    begin

    rd_addr <= tx_buffer*BUF_SIZE +
               tx_ptr + 1;

    tx_ptr <= tx_ptr + 1;
    end

	 end

        //--------------------------------------------------
        // CLEAR MODE
        //--------------------------------------------------

        CLEAR_MODE:
        begin

            tx_valid <= 1'b0;

            for(i=0;i<NUM_BUFFERS;i=i+1)
            begin

                buffer_len[i]   <= 0;
                buffer_valid[i] <= 0;
            end

            current_buffer <= 0;

            wr_ptr <= 0;

            tx_ptr <= 0;

            receiving_packet <= 0;

            overflow_error <= 0;

            state <= RX_MODE;

        end

        endcase

    end

end

endmodule