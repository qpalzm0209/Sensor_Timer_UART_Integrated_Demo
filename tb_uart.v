
`timescale 1ns / 1ps

module tb_uart ();

    parameter BAUD = 9600;
    parameter BAUD_PERIOD = (100_000_000 / BAUD) * 10;  //104_160

    reg clk, rst, rx;
    wire tx;
    reg [7:0] test_data;
   
    Top dau(
        .iClk   (clk),
        .iRst   (rst),

        // UART
        .iRx    (rx),
        .oTx    (tx),

        // Switches
        // iSw0: watch mode (0 stopwatch / 1 clock)
        // iSw1: watch display (0 sec:cs / 1 hour:min)
        // iSw2: display source group (0 watch / 1 sensor)
        // iSw3: sensor select when iSw2=1 (0 sr04 / 1 dht11)
        /*input*/    .iSw0  (),
        /*input*/    .iSw1  (),
        /*input*/    .iSw2  (),
        /*input*/    .iSw3  (),

        // Buttons
        /*input*/    .iBtnC (),
        /*input*/    .iBtnU (),
        /*input*/    .iBtnD (),
        /*input*/    .iBtnL (),
        /*input*/    .iBtnR (),

        // HC-SR04
        /*input */   .iSr04Echo     (),
        /*output*/   .oSr04Trig     (),

        // DHT11 (single-wire data)
        /*inout*/    .ioDht11Data   (),

        // FND
        /*output [3:0]*/ .oFndCom   (),
        /*output [7:0]*/ .oFndFont  ()
    );

    always #5 clk = ~clk;
    integer i, j;

    task uart_sender();
        begin
            rx = 0;
            #(BAUD_PERIOD);

            for (i=0; i<8; i=i+1) begin
                rx = test_data[i];
                #(BAUD_PERIOD);
            end

            rx = 1'b1;
            #(BAUD_PERIOD);
        end
    endtask

    initial begin
        #0;
        clk = 0;
        rx = 1;
        rst = 1;
        test_data = 8'h31; //ascii '1'
        repeat (5) @(posedge clk);
        rst = 1'b0;
        
        #104_160;

        for (j=0; j<20; j=j+1) begin
            test_data = 8'h30 + j;
            uart_sender();
        end

         for (j=0; j<12; j=j+1) begin
            #(BAUD_PERIOD);
        end
        $finish;
    end
endmodule
