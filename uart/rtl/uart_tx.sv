module uart_tx (
    input  logic       clk,
    input  logic       reset,
    input  logic       tick,
    input  logic [7:0] tx_data,
    input  logic       tx_start,
    output logic       tx,
    output logic       tx_busy
);

    typedef enum logic [1:0] {
        IDLE  = 2'b00,
        START,
        DATA,
        STOP
    } tx_state_e;

    //Reg, Next 형태가 아닌 ff를 이용한 sequential logic
    tx_state_e state;
    logic [3:0] tick_cnt;
    logic [2:0] bit_cnt;
    logic [7:0] shift_reg;  //데이터 하나씩 shift하면서 출력

    always_ff @(posedge clk, posedge reset) begin
        if (reset) begin
            state     <= IDLE;
            tick_cnt  <= 0;
            bit_cnt   <= 0;
            shift_reg <= 0;
            tx        <= 1'b1;  //IDLE일 때 1 유지
            tx_busy   <= 1'b0;
        end else begin
            case (state)
                IDLE: begin
                    tx      <= 1'b1;
                    tx_busy <= 0;   //tx_done 역할이므로 IDLE에 와서 busy 0으로
                    if (tx_start) begin
                        shift_reg <= tx_data;
                        tick_cnt  <= 0;
                        bit_cnt   <= 0;
                        tx_busy   <= 1'b1;  //tx_done과 같으므로 start 되기 전에 1로
                        state     <= START;
                    end
                end
                START: begin
                    tx <= 1'b0;     //얘네는 한 클럭 밀려도 상관 x
                    if (tick) begin
                        if (tick_cnt == 15) begin
                            tick_cnt <= 0;
                            state    <= DATA;
                        end else begin
                            tick_cnt <= tick_cnt + 1;
                        end
                    end
                end
                DATA: begin
                    tx <= shift_reg[0];  //LSB First
                    if (tick) begin
                        if (tick_cnt == 15) begin
                            tick_cnt  <= 0;
                            shift_reg <= {1'b0, shift_reg[7:1]};
                            if(bit_cnt == 7) begin  //이렇게 하면 마지막 bit 못 보내는 거 아닌가,,/? 아님 위에서 먼저 보내고 bit_cnt 비교하니까까
                                bit_cnt <= 0;
                                state   <= STOP;
                            end else begin
                                bit_cnt <= bit_cnt + 1;
                            end
                        end else begin
                            tick_cnt <= tick_cnt + 1;
                        end
                    end
                end
                STOP: begin
                    tx <= 1'b1; 
                    if (tick) begin
                        if (tick_cnt == 15) begin
                            tick_cnt <= 0;
                            tx_busy <= 1'b0;
                            state    <= IDLE;
                        end else begin
                            tick_cnt <= tick_cnt + 1;
                        end
                    end
                end
                default: begin
                    state <= IDLE;
                    tx    <= 1'b1;
                end
            endcase
        end
    end

endmodule
