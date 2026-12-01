module serial_endpoint (
    input wire clk,
    input wire cs,

    input wire rx,
    output wire tx,

    input wire [31:0] tx_data,
    output reg [31:0] rx_data,

    output reg data_valid,

    // Senales de observacion para GTKWave
    output reg [4:0] bit_count,
    output reg [31:0] tx_complete_word, // Palabra completa de 32 bits cargada para transmitir
    output wire [31:0] debug_tx_shift,  // Registro de corrimiento TX en tiempo real
    output wire [31:0] debug_rx_shift   // Registro de corrimiento RX en tiempo real
);

    reg [31:0] tx_shift;
    reg [31:0] rx_shift;

    reg [4:0] tx_bit_count;
    reg tx_active;

    // La salida TX siempre expone el MSB actual del registro de corrimiento
    assign tx = (cs && tx_active) ? tx_shift[31] : 1'b0;

    // Exponer registros internos de corrimiento
    assign debug_tx_shift = tx_shift;
    assign debug_rx_shift = rx_shift;

    // --------------------------------------------------------
    // TRANSMISOR (Flanco de subida)
    // Carga la palabra de 32 bits y la va desplazando bit a bit
    // --------------------------------------------------------
    always @(posedge clk or negedge cs) begin
        if (!cs) begin
            tx_shift         <= 32'b0;
            tx_complete_word <= 32'b0;
            tx_bit_count     <= 5'd0;
            tx_active        <= 1'b0;
        end
        else begin
            if (!tx_active) begin
                // Primer flanco tras activar CS: carga los 32 bits iniciales
                tx_shift         <= tx_data;
                tx_complete_word <= tx_data;
                tx_bit_count     <= 5'd0;
                tx_active        <= 1'b1;
            end
            else if (tx_bit_count == 5'd31) begin
                // Ya salieron los 32 bits: carga la siguiente palabra completa
                tx_shift         <= tx_data;
                tx_complete_word <= tx_data;
                tx_bit_count     <= 5'd0;
            end
            else begin
                // Corrimiento de 1 bit hacia la izquierda
                tx_shift     <= {tx_shift[30:0], 1'b0};
                tx_bit_count <= tx_bit_count + 5'd1;
            end
        end
    end

    // --------------------------------------------------------
    // RECEPTOR (Flanco de bajada)
    // Ingresa cada bit por la derecha y desplaza hacia la izquierda.
    // Al llegar al bit 31 (32 bits recibidos), publica rx_data.
    // --------------------------------------------------------
    always @(negedge clk or negedge cs) begin
        if (!cs) begin
            rx_shift   <= 32'b0;
            rx_data    <= 32'b0;
            bit_count  <= 5'd0;
            data_valid <= 1'b0;
        end
        else if (tx_active) begin
            data_valid <= 1'b0;

            // Corrimiento de 1 bit: entra el nuevo bit por el LSB
            rx_shift <= {rx_shift[30:0], rx};

            if (bit_count == 5'd31) begin
                // Se completaron los 32 corrimientos
                rx_data    <= {rx_shift[30:0], rx};
                data_valid <= 1'b1;
                bit_count  <= 5'd0;
            end
            else begin
                bit_count <= bit_count + 5'd1;
            end
        end
    end

endmodule


