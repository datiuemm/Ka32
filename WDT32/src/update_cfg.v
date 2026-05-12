module update_cfg (
    input             clk,
    input             rst,
    input             wdt_en,      // Tín hiệu Enable hiện tại từ thanh ghi CTL
    
    // Kết nối với HWIF của CSR (từ output của module CSR)
    input      [31:0] cfg1_shadow_val, 
    input      [1:0]  pwd_mode_shadow, 
    input      [1:0]  clk_div_shadow,  
    
    // Kết nối trả ngược lại STAT/CFG_A của CSR
    output reg [31:0] cfg1_active_val,
    output reg [1:0]  pwd_mode_active,
    output reg [1:0]  clk_div_active
);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cfg1_active_val <= 32'h0;
            pwd_mode_active <= 2'b00;
            clk_div_active  <= 2'b00;
        end 
        else begin
            // Chỉ cập nhật từ Shadow (B) sang Active (A) khi Watchdog ĐANG TẮT
            if (!wdt_en) begin
                cfg1_active_val <= cfg1_shadow_val;
                pwd_mode_active <= pwd_mode_shadow;
                clk_div_active  <= clk_div_shadow;
            end
            // Nếu wdt_en == 1, giá trị cũ được giữ nguyên nhờ cơ chế suy luận latch/flip-flop của always block
        end
    end

endmodule
