/*
[TB_INFO_START]
Name: tb_dht11_controller
Target: dht11_controller
Role: DHT11 컨트롤러 단독 검증 테스트벤치
Scenario:
  - 1us tick 펄스를 생성해 DUT 시간축을 명확히 모델링
  - 단선 라인(ioData) 센서 응답 모델로 40-bit 프레임 전송
  - Hum/Temp/Checksum 정상 케이스를 1회 검증
CheckPoint:
  - oDataValid assertion 확인
  - 수신 humidity/temperature 값 일치 확인
  - 타임아웃 가드로 무한 대기 방지
[TB_INFO_END]
*/

`timescale 1ns / 1ps

module tb_dht11_controller;
  localparam integer CLK_PERIOD_NS   = 100;       // 10MHz
  localparam integer CLK_PER_US      = 10;        // 1us = 10 cycles @10MHz
  localparam integer START_GUARD_US  = 25_000;    // 25ms 

  reg iClk;
  reg iRst;
  reg iStart;
  reg iTickUs;
  reg rSensorPullDownEn;//1이면 input, 0이면 output

  // Tick divider for iTickUs pulse generation
  reg [7:0] rTickDiv;

  tri1 ioData;
  assign ioData = rSensorPullDownEn ? 1'b0 : 1'bz;// fpga input 받는 상태 : fpga output 내보내는 상태 

  wire [7:0] oHumInt;
  wire [7:0] oTempInt;
  wire       oDataValid;

  // initial begin
  //   $dumpfile("tb_dht11_controller.vcd");
  //   $dumpvars(0, tb_dht11_controller);
  // end

  // 10MHz clock
  always #(CLK_PERIOD_NS/2) iClk = ~iClk;

  // 1us tick pulse: high for one clock
  always @(posedge iClk or posedge iRst) begin
    if (iRst) begin
      rTickDiv <= 8'd0;
      iTickUs  <= 1'b0;
    end else begin
      if (rTickDiv == CLK_PER_US - 1) begin
        rTickDiv <= 8'd0;
        iTickUs  <= 1'b1;
      end else begin
        rTickDiv <= rTickDiv + 1'b1;
        iTickUs  <= 1'b0;
      end
    end
  end

  dht11_controller #(
    .START_LOW_MS(1),
    .START_RELEASE_US(20),
    .RESP_TIMEOUT_US(200),
    .BIT_TIMEOUT_US(120)
  ) dut (
    .iClk(iClk),
    .iRst(iRst),
    .iTickUs(iTickUs),
    .iStart(iStart),
    .ioData(ioData),
    .oHumInt(oHumInt),
    .oTempInt(oTempInt),
    .oDataValid(oDataValid)
  );

  task wait_us(input integer n_us);
    integer i;
    begin
      for (i = 0; i < n_us; i = i + 1) begin
        @(posedge iClk);
        while (iTickUs !== 1'b1) @(posedge iClk);
      end
    end
  endtask

  task dht_send_bit(input bit_value);
    begin
      rSensorPullDownEn = 1'b1;
      wait_us(50);//start
      rSensorPullDownEn = 1'b0;
      if (bit_value) wait_us(70);//send 1
      else           wait_us(28);//send 0
    end
  endtask

  task dht_send_byte(input [7:0] byte_value);
    integer i;
    begin
      for (i = 7; i >= 0; i = i - 1) begin
        dht_send_bit(byte_value[i]);
      end
    end
  endtask

  task dht11_respond_once(
    input [7:0] hum_i,    // 습도 정수부 (Humidity Integer)
    input [7:0] hum_d,    // 습도 소수부 (Humidity Decimal)
    input [7:0] temp_i,   // 온도 정수부 (Temperature Integer)
    input [7:0] temp_d    // 온도 소수부 (Temperature Decimal)
  );
    reg [7:0] checksum;
    integer guard;//time out guard
    begin

      //Sensor modeling start

      checksum = hum_i + hum_d + temp_i + temp_d;

      // Host START_LOW -> START_HIGH 대기
      guard = 0;
      while ((ioData !== 1'b0) && (guard < START_GUARD_US)) begin
        wait_us(1);
        guard = guard + 1;
      end
      if (ioData !== 1'b0) begin
        $display("dht model timeout waiting host start low");
        $finish;
      end

      guard = 0;
      while ((ioData !== 1'b1) && (guard < START_GUARD_US)) begin
        wait_us(1);
        guard = guard + 1;
      end
      if (ioData !== 1'b1) begin
        $display("dht model timeout waiting host release");
        $finish;
      end

      // Sensor ACK: 80us low + 80us high
      wait_us(30);
      rSensorPullDownEn = 1'b1;
      wait_us(80);
      rSensorPullDownEn = 1'b0;
      wait_us(80);

      // 40-bit payload
      dht_send_byte(hum_i);
      dht_send_byte(hum_d);
      dht_send_byte(temp_i);
      dht_send_byte(temp_d);
      dht_send_byte(checksum);

      //sensor modeling end

      //fpgat output
      // 마지막 비트 종료
      rSensorPullDownEn = 1'b1;
      wait_us(50);
      rSensorPullDownEn = 1'b0;
    end
  endtask

  initial begin
    #(80_000_000);
    $display("tb_dht11_controller global timeout");
    $finish;
  end


  initial begin
    iClk = 1'b0;
    iRst = 1'b1;
    iStart = 1'b0;
    iTickUs = 1'b0;
    rTickDiv = 8'd0;
    rSensorPullDownEn = 1'b0;

    repeat (10) @(posedge iClk);
    iRst = 1'b0;

    fork
      begin
        dht11_respond_once(8'd55, 8'd0, 8'd24, 8'd0);
      end
      begin
        @(posedge iClk);
        iStart <= 1'b1;
        @(posedge iClk);
        iStart <= 1'b0;
      end
    join

    @(posedge oDataValid);

    // oDataValid가 떴으므로 바로 데이터 검증
    if (oHumInt  !== 8'd55) begin
      $display("dht11 humidity mismatch: %0d", oHumInt);
      $finish;
    end
    if (oTempInt !== 8'd24) begin
      $display("dht11 temperature mismatch: %0d", oTempInt);
      $finish;
    end

    $display("tb_dht11_controller finished: hum=%0d temp=%0d oDataValid=%0d", oHumInt, oTempInt, oDataValid);
    $finish;
  end

endmodule
