# Sensor Timer UART Integrated Demo

## 프로젝트 개요

DHT11 온습도 센서, SR04 초음파 센서, Stopwatch/Watch, UART, FND 표시를 하나의 FPGA 데모로 통합한 프로젝트입니다.

## 목표 동작

- DHT11에서 온습도 데이터를 수집합니다.
- SR04 센서 trigger/echo를 이용해 거리 측정을 수행합니다.
- Stopwatch/Watch 기능으로 시간 값을 생성하고 저장합니다.
- UART를 통해 센서/시간 데이터를 ASCII 형태로 송신합니다.
- FND를 통해 현재 상태 또는 측정값을 표시합니다.

## 기술 스택

| 구분 | 내용 |
| --- | --- |
| 핵심 개념 | DHT11, SR04, UART, baud rate, FIFO, stopwatch, clock generation, FND scan |
| 사용 장비 | Basys3 FPGA, DHT11 센서, HC-SR04 계열 초음파 센서, 7-segment FND |
| 사용 언어 | Verilog |
| 개발 도구 | Vivado, HDL simulation testbench |

## 시스템 구조

```text
Top
├─ dht11_controller
├─ sr04_controller
├─ watch_top
│  ├─ stopwatch
│  ├─ stopwatch_mem
│  └─ clock_core
├─ tx_fifo_top
│  ├─ Fifo
│  ├─ uart_ascii_sender
│  └─ uart_tx
├─ uart_rx
├─ uart_ascii_decoder
├─ fnd_controller
├─ control_unit
├─ button_sync
└─ gen_clk
```

- `Top`: 센서 입력, UART, FND, watch/stopwatch 기능을 묶는 최상위 모듈입니다.
- `dht11_controller`: DHT11 one-wire timing과 데이터 수신을 처리합니다.
- `sr04_controller`: trigger pulse 생성과 echo width 측정을 통해 거리 값을 계산합니다.
- `watch_top`: 시계/스톱워치 관련 시간 생성 및 저장 흐름을 담당합니다.
- `tx_fifo_top`: 송신할 ASCII 데이터를 FIFO에 저장하고 UART TX로 내보냅니다.
- `uart_ascii_sender`, `uart_ascii_decoder`: UART 데이터와 사람이 읽기 쉬운 ASCII 표현을 변환합니다.
- `fnd_controller`: 센서 값 또는 시간 값을 FND에 표시합니다.

## 검증 방식

- `tb_top`, `tb_dht11_controller`, `tb_sr04_controller`, `tb_uart` 등으로 센서 제어와 UART 송수신 동작을 부분 검증할 수 있습니다.
