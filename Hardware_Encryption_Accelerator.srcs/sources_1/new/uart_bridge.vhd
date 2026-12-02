--this is gonna be used to combine everything p much
--I should have called it main.vhd or smthn, I dont feel like renaming it

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity uart_bridge is
    port(
        sys_clk : in std_logic;
        uart_rxd : in std_logic;
        uart_txd : out std_logic;
        btn3 : in std_logic;
        btn2 : in std_logic
    );
end uart_bridge;

architecture Behavioral of uart_bridge is

    signal rx_data : std_logic_vector(7 downto 0);
    signal rx_valid : std_logic;
    signal tx_data : std_logic_vector(7 downto 0);
    signal tx_valid : std_logic;
    signal tx_busy : std_logic;

begin

end Behavioral;
