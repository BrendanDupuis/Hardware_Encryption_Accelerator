
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.AES_Library.all;

entity AES_State_Machine is
    port (
        clk : in std_logic;
        reset : in std_logic;
        encrypt : in std_logic;
        decrypt : in std_logic;
        message_in : in message_t;
        length : in integer range 0 to 255;
        message_out : out message_t;
        nonce_out : out nonce_t;
        nonce_valid : out std_logic;
        busy : out std_logic;
        done : out std_logic;
        nonce_cycles : out unsigned(31 downto 0);
        encrypt_cycles : out unsigned(31 downto 0);
        decrypt_cycles : out unsigned(31 downto 0)
    );
end AES_State_Machine;

architecture Behavioral of AES_State_Machine is
    --AES signals
    signal aes_start : std_logic := '0';
    signal aes_done : std_logic;
    signal aes_result : message_t;
    --Nonce generation signals
    signal prng_start : std_logic := '0';
    signal prng_valid : std_logic;
    signal prng_nonce : nonce_t;
    --Save the generated nonce to use for decryption
    signal saved_nonce : nonce_t := (others => '0');
    signal valid_nonce : std_logic := '0';
    --Keep track of clock cycles for each operation
    signal cycle_count : unsigned(31 downto 0) := (others => '0');
    --0 = encrypting, 1 = decrypting
    signal decrypt_mode : std_logic := '0';
    --State machine
    type state_t is (idle, generating_nonce, starting_aes, processing);
    signal state : state_t := idle;

begin
    nonce_out <= saved_nonce;
    nonce_valid <= valid_nonce;
    AES_Core : entity work.AES_CTR
        port map (
            clk => clk,
            start => aes_start,
            message_in => message_in,
            length => length,
            nonce => saved_nonce,
            message_out => aes_result,
            done => aes_done
        );
    Nonce_Generator : entity work.PRNG
        port map (
            clk => clk,
            start => prng_start,
            nonce_out => prng_nonce,
            valid_out => prng_valid
        );

    process(clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                --Initialize signals and return to idle
                aes_start <= '0';
                prng_start <= '0';
                saved_nonce <= (others => '0');
                valid_nonce <= '0';
                message_out <= (others => (others => '0'));
                busy <= '0';
                done <= '0';
                nonce_cycles <= (others => '0');
                encrypt_cycles <= (others => '0');
                decrypt_cycles <= (others => '0');
                cycle_count <= (others => '0');
                decrypt_mode <= '0';
                state <= idle;
            else
                --Start signals should only be high for one clock cycle
                aes_start <= '0';
                prng_start <= '0';
                case state is
                    when idle => --wait for button press for either encrypion or decryption
                        if encrypt = '1' then
                            busy <= '1';
                            done <= '0';
                            valid_nonce <= '0';
                            decrypt_mode <= '0';

                            --Reset clock cycle count
                            nonce_cycles <= (others => '0');
                            encrypt_cycles <= (others => '0');
                            decrypt_cycles <= (others => '0');
                            cycle_count <= (others => '0');
                            --get new nonce
                            prng_start <= '1';
                            state <= generating_nonce;

                        elsif decrypt = '1' and valid_nonce = '1' then
                            --Decrypt using the previously generated nonce
                            busy <= '1';
                            done <= '0';
                            decrypt_mode <= '1';
                            decrypt_cycles <= (others => '0');
                            cycle_count <= (others => '0');
                            state <= starting_aes;

                        end if;

                    when generating_nonce => --**State to generate the nonce (wait for it to be finished geenrating)
                        --Count clock cycles until nonce is generated
                        if prng_start = '1' then
                            cycle_count <= (others => '0');
                        else
                            cycle_count <= cycle_count + 1;
                        end if;
                        if prng_valid = '1' then
                            --Save nonce and number of cycles to generate it
                            saved_nonce <= prng_nonce;
                            valid_nonce <= '1';
                            nonce_cycles <= cycle_count + 1;
                            state <= starting_aes;
                        end if;

                    when starting_aes =>  --**state to state the aes cycle
                        cycle_count <= (others => '0');
                        aes_start <= '1';
                        state <= processing;

                    when processing =>  --**State waiting on aes-ctr to finish (can be either encryption or decryption)
                        --count clock cycles & save when done
                        if aes_start = '1' then
                            cycle_count <= (others => '0');
                        else
                            cycle_count <= cycle_count + 1;
                        end if;

                        if aes_done = '1' then
                            if decrypt_mode = '1' then
                                decrypt_cycles <= cycle_count + 1;
                            else
                                encrypt_cycles <= cycle_count + 1;
                            end if;
                            --save aes result
                            message_out <= aes_result;
                            --signal done
                            busy <= '0';
                            done <= '1';
                            state <= idle;
                        end if;
                        
                end case;
            end if;
        end if;
    end process;
end Behavioral;
