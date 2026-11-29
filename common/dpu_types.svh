`ifndef DPU_TYPES_SVH
`define DPU_TYPES_SVH

typedef enum logic [2:0] {
    IDLE_STATE,
    READ_STATE,
    WRITE_STATE,
    DONE_STATE,
    ERROR_STATE
} state_t;

`endif
