package alu_pkg;

    // Регистры.

    typedef enum logic [1:0] {
        OP,
        MODE,
        ID_MASK
    } reg_e;

    // Адреса.

    logic [7:0] addr_map [reg_e] = '{
        OP     : 8'h0,
        MODE   : 8'h4,
        ID_MASK: 8'h8
    };

    // Операции.

    typedef enum logic [1:0] {
        ADD,
        SUB,
        XOR,
        NOT
    } op_e;

endpackage
