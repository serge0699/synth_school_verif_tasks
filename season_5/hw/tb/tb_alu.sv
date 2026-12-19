// Модуль верификационного окружения.
module tb_alu;



    /* Пакет. */

    import alu_pkg::*;



    /* Сигналы для подключения к тестируемому модулю. */

    // Тактовый сигнал и сигнал сброса.

    logic        clk_i;
    logic        aresetn_i;

    // APB.

    logic        psel_i;
    logic        penable_i;
    logic        pwrite_i;
    logic [ 7:0] paddr_i;
    logic [31:0] pwdata_i;
    logic        pready_o;
    logic [31:0] prdata_o;

    // AXI-Stream.

    logic [31:0] tdata_i;
    logic [ 3:0] tstrb_i;
    logic        tvalid_i;
    logic [ 3:0] tid_i;
    logic        tready_o;
    logic [31:0] tdata_o;
    logic [ 3:0] tstrb_o;
    logic        tvalid_o;
    logic [ 3:0] tid_o;
    logic        tready_i;



    /* Генерация тактового сигнала. */

    parameter CLK_PERIOD = 10;

    initial begin
        clk_i <= 1'b0;
        forever begin
            #(CLK_PERIOD/2) clk_i = ~clk_i;
        end
    end



    /* Тестируемый модуль. */

    alu DUT (

        .clk_i     ( clk_i     ),
        .aresetn_i ( aresetn_i ),

        .psel_i    ( psel_i    ),
        .penable_i ( penable_i ),
        .pwrite_i  ( pwrite_i  ),
        .paddr_i   ( paddr_i   ),
        .pwdata_i  ( pwdata_i  ),
        .pready_o  ( pready_o  ),
        .prdata_o  ( prdata_o  ),

        .tdata_i   ( tdata_i   ),
        .tstrb_i   ( tstrb_i   ),
        .tvalid_i  ( tvalid_i  ),
        .tid_i     ( tid_i     ),
        .tready_o  ( tready_o  ),
        .tdata_o   ( tdata_o   ),
        .tstrb_o   ( tstrb_o   ),
        .tvalid_o  ( tvalid_o  ),
        .tid_o     ( tid_o     ),
        .tready_i  ( tready_i  )

    );



    /* Пакеты. */

    typedef struct {
        rand logic [ 7:0] paddr;
        rand logic        pwrite;
        rand logic [31:0] pwdata;
             logic [31:0] prdata;
    } apb_pkt_t;

    typedef struct {
        rand logic [31:0] tdata;
        rand logic [ 3:0] tstrb;
        rand logic [ 3:0] tid;
    } axis_pkt_t;



    /* Группы покрытия. */

    covergroup apb_cg_t with function sample(apb_pkt_t p);

        paddr_cp: coverpoint p.paddr {
            bins op      = {addr_map[OP     ]};
            bins mode    = {addr_map[MODE   ]};
            bins id_mask = {addr_map[ID_MASK]};
        }

        op_cp: coverpoint p.pwdata iff(p.paddr == addr_map[OP]) {
            bins ops [] = {ADD, SUB, XOR, NOT};
        }

        // TODO: Реализуйте точки покрытия для записываемых
        //       значений регистров MODE и ID_MASK.

        // TODO: Реализуйте перекрестное покрытие.
        //       Самостоятельно определите bins согласно спецификации.

    endgroup

    apb_cg_t apb_cg = new();



    /* SVA. */

    // TODO: Проанализруйте SVA стабильность TVALID ниже.

    property pTvalidStable;
        tvalid_o & ~tready_i |-> ##1 tvalid_o
    endproperty

    apTvalidStable: assert property(
        @(posedge clk_i) disable iff(!aresetn_i) pTvalidStable
    );

    // TODO: Реализуйте проверку стабильности TDATA, TSTRB и TID.

    // TODO: Реализуйте аналогичные проверки для входного AXI-Stream.



    /* SVC. */

    // TODO: Проанализруйте SVC на один из возможных вариантов рукопожатия ниже.


    property pTvalidFirst;
        (tvalid_i & ~tready_o) ##1 (tvalid_i & tready_o)
    endproperty

    cpTvalidFirst: cover property(
        @(posedge clk_i) disable iff(!aresetn_i) pTvalidFirst
    );


    // TODO: Покройте два других варианта. Ориентируйтесь на спецификацию.

    // TODO: Реализуйте аналогичное покрытие для выходного AXI-Stream.



    /* Mailbox. */

    mailbox#(apb_pkt_t ) apb_in_mbx   = new();
    mailbox#(axis_pkt_t) axis_in_mbx  = new();
    mailbox#(axis_pkt_t) axis_out_mbx = new();



    /* Счётчики. */

    int axis_sent;
    int axis_checked;



    /* Сброс. */

    // Генерация.

    task automatic reset_gen();
        aresetn_i <= 1'b0;
        #(5*CLK_PERIOD);
        aresetn_i <= 1'b1;
    endtask

    // Сброс APB.

    task automatic apb_reset();
        psel_i    <= 1'b0;
        penable_i <= 1'b0;
    endtask

    // Сброс AXI-Stream.

    task automatic axis_reset();
        tvalid_i <= 1'b0;
        tready_i <= 1'b1;
    endtask

    // Ожидание.

    task automatic reset_wait();
        wait(!aresetn_i);
        apb_reset ();
        axis_reset();
        wait(aresetn_i);
    endtask



    /* Входные воздействия. */

    // Запись APB.

    task automatic apb_write(apb_pkt_t p);
        // Select.
        @(posedge clk_i);
        psel_i   <= 1'b1;
        pwrite_i <= 1'b1;
        paddr_i  <= p.paddr;
        pwdata_i <= p.pwdata;
        // Write.
        @(posedge clk_i);
        penable_i <= 1'b1;
        do begin
            @(posedge clk_i);
        end
        while(!pready_o);
        // Drop.
        psel_i    <= 1'b0;
        penable_i <= 1'b0;
    endtask

    // TODO: Реализуйте чтение по APB.

    // Запись AXI-Stream.

    task automatic axis_write(axis_pkt_t p);
        @(posedge clk_i);
        tvalid_i <= 1'b1;
        tdata_i  <= p.tdata;
        tstrb_i  <= p.tstrb;
        tid_i    <= p.tid;
        do begin
            @(posedge clk_i);
        end
        while(!tready_o);
        // Drop.
        tvalid_i <= 1'b0;
        // Счётчик отправленных транзакций.
        axis_sent++;
    endtask



    /* Мониторинг. */

    // APB.

    task automatic apb_monitor(output apb_pkt_t p);
        // Ожидание.
        do begin
            @(posedge clk_i);
        end
        while(!(psel_i & penable_i & pready_o));
        // Сохранение.
        p.paddr  = paddr_i;
        p.pwrite = pwrite_i;
        p.pwdata = pwdata_i;
        p.prdata = prdata_o;
    endtask

    // TODO: Реализуйте мониторинг AXI-Stream.

    initial begin
        forever begin
            apb_pkt_t p;
            apb_monitor(p);
            
            // TODO: Реализуйте сбор покрытия только при записи по APB.
    
            apb_in_mbx.put(p);
        end
    end



    /* Проверка. */

    // TODO: Реализуйте проверку.
    //       Взаимодействуйте с mailbox.

    initial begin
        forever begin
            axis_pkt_t in_p, out_p;
            axis_in_mbx .get(in_p);
            axis_out_mbx.get(out_p);
            // TODO: Сравните входную и выходную транзакции.

            // Счётчик проверенных транзакций.
            axis_checked++;
        end
    end



    /* Тесты. */

    // Базовый тест.

    task basic_test();
        apb_pkt_t p;
        p = '{paddr: addr_map[OP     ], pwdata: NOT, default: '0}; apb_write(p);
        p = '{paddr: addr_map[MODE   ], pwdata:   1, default: '0}; apb_write(p);
        p = '{paddr: addr_map[ID_MASK], pwdata:  '1, default: '0}; apb_write(p);
        repeat(32) begin
            axis_pkt_t p;
            void'(std::randomize(p));
            axis_write(p);
        end
    endtask

    // Базовый тест + тест в режиме bypass.

    task bypass_test();
        apb_pkt_t p;
        p = '{paddr: addr_map[MODE], pwdata: 0, default: '0}; apb_write(p);
        repeat(32) begin
            axis_pkt_t p;
            void'(std::randomize(p));
            axis_write(p);
        end
    endtask

    // TODO: Добавьте тестовых сценариев.
    //       Особое внимание обратите внимание на TREADY.


    // Таймаут теста.

    task automatic timeout(int timeout_cycles = 100000);
        repeat(timeout_cycles) @(posedge clk_i);
        $error("Test timeout!");
        $finish();
    endtask


    /* Основные initial. */

    // Сброс.

    initial reset_gen();
    
    // Тесты.

    initial begin
        // Сброс.
        reset_wait();
        // Тесты.
        basic_test ();
        bypass_test();
        // Ожидание проверки всех транзакций.
        wait(axis_checked == axis_sent);
        // Завершение симуляции.
        $finish();
    end

    // Таймаут.

    initial timeout();


endmodule
