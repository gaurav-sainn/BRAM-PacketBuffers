`timescale 1ns/1ps

module tb_packet_buffer_bram;

reg         clk;
reg         rst_n;

reg  [7:0]  rx_data;
reg         rx_valid;

wire [7:0]  tx_data;
wire        tx_valid;

wire        overflow_error;

//-----------------------------------------------------
// DUT
//-----------------------------------------------------

packet_buffer_bram dut
(
    .clk            (clk),
    .rst_n          (rst_n),

    .rx_data        (rx_data),
    .rx_valid       (rx_valid),

    .tx_data        (tx_data),
    .tx_valid       (tx_valid),

    .overflow_error (overflow_error)
);

//-----------------------------------------------------
// CLOCK
//-----------------------------------------------------

initial
begin
    clk = 0;
    forever #5 clk = ~clk;
end

//-----------------------------------------------------
// SEND BYTE
//-----------------------------------------------------

task send_byte;
input [7:0] data;
begin

    @(posedge clk);

    rx_valid <= 1'b1;
    rx_data  <= data;

    @(posedge clk);

    rx_valid <= 1'b0;
    rx_data  <= 8'h00;

end
endtask

//-----------------------------------------------------
// PACKET 1
//-----------------------------------------------------

task send_packet1;
begin
    send_byte("$");
    send_byte("H");
    send_byte("E");

    send_byte("$");

    send_byte("H");
    send_byte("E");
    send_byte("L");
    send_byte("L");
    send_byte("O");
    send_byte("*");
end
endtask

//-----------------------------------------------------
// PACKET 2
//-----------------------------------------------------

task send_packet2;
begin
    send_byte("$");
    send_byte("W");
    send_byte("O");

    send_byte("$");

    send_byte("W");
    send_byte("O");
    send_byte("R");
    send_byte("L");
    send_byte("D");
    send_byte("*");
end
endtask

//-----------------------------------------------------
// PACKET 3
//-----------------------------------------------------

task send_packet3;
begin
    send_byte("$");
    send_byte("A");
    send_byte("S");
    send_byte("I");
    send_byte("C");
    send_byte("*");
end
endtask

//-----------------------------------------------------
// PACKET 4
//-----------------------------------------------------

task send_packet4;
begin
    send_byte("$");
    send_byte("F");
    send_byte("P");
    send_byte("G");
    send_byte("A");
    send_byte("*");
end
endtask

//-----------------------------------------------------
// PACKET 5
//-----------------------------------------------------

task send_packet5;
begin
    send_byte("$");
    send_byte("V");
    send_byte("L");
    send_byte("S");
    send_byte("I");
    send_byte("*");
end
endtask

//-----------------------------------------------------
// DISPLAY HEADER
//-----------------------------------------------------

initial
begin

    $display("");
    $display("=================================");
    $display(" BRAM Packet Buffer Test");
    $display("=================================");
    $display("");

end

//-----------------------------------------------------
// TX MONITOR
//-----------------------------------------------------

integer packet_count;

initial
begin
    packet_count = 0;
end

reg first_tx;

initial
    first_tx = 1'b1;

always @(posedge clk)
begin

    if(tx_valid)
    begin

        if(first_tx)
        begin
            first_tx <= 1'b0;
        end
        else
        begin
            $write("%c",tx_data);

            if(tx_data == "*")
            begin

                first_tx <= 1'b1;

                packet_count = packet_count + 1;

                $display("");

                case(packet_count)
                    1: $display("Buffer1 Packet Complete");
                    2: $display("Buffer2 Packet Complete");
                    3: $display("Buffer3 Packet Complete");
                    4: $display("Buffer4 Packet Complete");
                    5: $display("Buffer5 Packet Complete");
                endcase

                $display("");
            end
        end

    end

end
//-----------------------------------------------------
// OVERFLOW MONITOR
//-----------------------------------------------------

always @(posedge clk)
begin

    if(overflow_error)
    begin

        $display("");
        $display("ERROR : BUFFER OVERFLOW");
        $display("");
    end

end


//-----------------------------------------------------
// MAIN TEST
//-----------------------------------------------------

initial
begin

    rst_n    = 0;
    rx_valid = 0;
    rx_data  = 0;

    //---------------------------------
    // RESET
    //---------------------------------

    #50;
    rst_n = 1;

    //---------------------------------
    // SEND PACKETS
    //---------------------------------

    send_packet1;
    send_packet2;
    send_packet3;
    send_packet4;
    send_packet5;

    //---------------------------------
    // WAIT FOR ALL PACKETS
    //---------------------------------

    wait(packet_count == 5);

    #10000;

    $display("");
    $display("=================================");
    $display(" ALL 5 PACKETS TRANSMITTED");
    $display(" TEST PASSED");
    $display("=================================");
    $display("");

    $finish;

end


//-----------------------------------------------------
// TIMEOUT PROTECTION
//-----------------------------------------------------

initial
begin

    #50000;

    $display("");
    $display("=================================");
    $display(" TEST TIMEOUT");
    $display("=================================");
    $display("");

    $finish;

end

endmodule