module parity_checker_behavioral (
    input  logic [3:0] data,
    input  logic       p_even,
    input  logic       p_odd,
    output logic       error_even,
    output logic       error_odd,
    output logic       valid
);

    // -------------------------------------------------------------------------
    // Grupo Par: data[2], data[0], p_even
    // Paridad Par estricta: reduccion XOR del grupo debe ser 0.
    // Si es 1 hay error de paridad -> error_even activo.
    // -------------------------------------------------------------------------
    assign error_even = ^{data[2], data[0], p_even};

    // -------------------------------------------------------------------------
    // Grupo Impar: data[3], data[1], p_odd
    // Paridad Impar estricta: reduccion XOR del grupo debe ser 1.
    // Si es 0 hay error de paridad -> error_odd activo.
    // -------------------------------------------------------------------------
    assign error_odd = ~(^{data[3], data[1], p_odd});

    // -------------------------------------------------------------------------
    // valid: se activa solo si ambos grupos cumplen su regla de paridad
    // -------------------------------------------------------------------------
    assign valid = ~error_even & ~error_odd;

endmodule