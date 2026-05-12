`default_nettype none

module WDT32 (
    input  wire        clk,
    input  logic       rst_n, 

    // Interface CPU (Flat APB)
    input  wire [31:0] addr,
    input  wire        sel,
    input  wire        enable,
    input  wire        write,
    input  wire [31:0] wdata,
    input  wire [3:0]  be,
    output wire [31:0] rdata,
    output wire        ready,
    output wire        error,

    // Tín hiệu ra hệ hệ thống
    output wire        wdt_timeout,
    output wire        wdt_access_err,
    output wire        wdt_running_status
);

    //--------------------------------------------------------------------------
    // 1. APB Interface & CSR Instance
    //--------------------------------------------------------------------------
    apb4_intf #(32, 32) internal_apb();

    assign internal_apb.PADDR   = addr;
    assign internal_apb.PSEL    = sel;
    assign internal_apb.PENABLE = enable;
    assign internal_apb.PWRITE  = write;
    assign internal_apb.PWDATA  = wdata;
    assign internal_apb.PSTRB   = be;
    assign internal_apb.PPROT   = 3'b000;
    
    assign rdata = internal_apb.PRDATA;
    assign ready = internal_apb.PREADY;
    assign error = internal_apb.PSLVERR;

    WDT32__default_map_pkg::WDT32__default_map__in_t  hwif_in;
    WDT32__default_map_pkg::WDT32__default_map__out_t hwif_out;

    WDT32__default_map inst_csr (
        .clk(clk),
        .rst(!rst_n),
        .s_apb(internal_apb.slave),
        .hwif_in(hwif_in),
        .hwif_out(hwif_out)
    );

    //--------------------------------------------------------------------------
    // 2. Cấu hình Active (Kết quả sau khi qua module Update)
    //--------------------------------------------------------------------------
    wire [31:0] active_WDTLOAD;
    wire [1:0]  active_pwd_sel;
    wire [1:0]  active_div;

    // GỌI MODULE UPDATE CFG Ở ĐÂY
    wdt_cfg_shadow_reg inst_cfg_update (
        .clk              (clk),
        .rst              (!rst_n),
        .wdt_en           (hwif_out.WDT_reg.CTL.EN.value),
        
        // Data từ Shadow (B)
        .cfg1_shadow_val  (hwif_out.WDT_reg.CFG1_B.RL_VL.value),
        .pwd_mode_shadow  (hwif_out.WDT_reg.CFG2_B.PWD_MODE.value),
        .clk_div_shadow   (hwif_out.WDT_reg.CFG2_B.CLK_DIV.value),
        
        // Data trả ra bản Active (A)
        .cfg1_active_val  (active_WDTLOAD),
        .pwd_mode_active  (active_pwd_sel),
        .clk_div_active   (active_div)
    );

    // Trả ngược bản Active về thanh ghi A của CSR để CPU đọc được qua Bus
    assign hwif_in.WDT_reg.CFG1_A.RL_VL.next     = active_WDTLOAD;
    assign hwif_in.WDT_reg.CFG2_A.PWD_MODE.next = active_pwd_sel;
    assign hwif_in.WDT_reg.CFG2_A.CLK_DIV.next  = active_div;

    //--------------------------------------------------------------------------
    // 3. Các tín hiệu Core & Status
    //--------------------------------------------------------------------------
    wire [31:0] current_time;
    wire        wdt_running;
    wire        OE, tick;
    wire        bist_done, bist_pass, logic_start_BIST;
    wire        bist_WDTEN, logic_WDTFEED, logic_AE;
    wire [31:0] bist_WDTLOAD;

    clk_div inst_clk_div (
        .clk(clk),
        .rst_n(rst_n),
        .div(active_div), 
        .tick(tick)
    );

    check_access inst_check_access (
        .clk(clk),
        .rst_n(rst_n),
        .pwd_feed(hwif_out.WDT_reg.CTL.PWD.value),
        .pwd_sel(active_pwd_sel),
        .WDTFEED(logic_WDTFEED),
        .AE(logic_AE),
        .start_BIST(logic_start_BIST)
    );

    BIST inst_BIST (
        .clk(clk),
        .rst_n(rst_n),
        .start_BIST(logic_start_BIST),
        .tick(tick),
        .WDTTO(OE),
        .bist_WDTEN(bist_WDTEN),
        .bist_WDTLOAD(bist_WDTLOAD),
        .bist_done(bist_done),
        .bist_pass(bist_pass)
    );

    WDT32_core inst_WDT_core (
        .clk(clk),
        .rst_n(rst_n),
        .WDTEN(logic_start_BIST ? bist_WDTEN : hwif_out.WDT_reg.CTL.EN.value),
        .WDTLOAD(logic_start_BIST ? bist_WDTLOAD : active_WDTLOAD),
        .WDTFEED(hwif_out.WDT_reg.CTL.FEED.value || logic_WDTFEED),
        .tick(tick),
        .wdt_running(wdt_running),
        .WDTTO(OE),
        .WDTMR_out(current_time)
    );

    //--------------------------------------------------------------------------
    // 4. Mapping về STAT registers
    //--------------------------------------------------------------------------
    assign hwif_in.WDT_reg.STAT1.CUR_TIME.next = current_time;
    assign hwif_in.WDT_reg.STAT2.RUNNING.next  = wdt_running;
    assign hwif_in.WDT_reg.STAT2.OE.next       = OE;
    assign hwif_in.WDT_reg.STAT2.AE.next       = logic_AE;
    assign hwif_in.WDT_reg.STAT2.Combined.next = OE || logic_AE;
    assign hwif_in.WDT_reg.STAT2.BIST_EN.next   = logic_start_BIST;
    assign hwif_in.WDT_reg.STAT2.BIST_DONE.next = bist_done;
    assign hwif_in.WDT_reg.STAT2.BIST_PASS.next = bist_pass;

    assign wdt_timeout        = OE;
    assign wdt_access_err     = logic_AE;
    assign wdt_running_status = wdt_running;

endmodule
