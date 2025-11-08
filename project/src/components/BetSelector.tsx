import { Minus, Plus } from 'lucide-react';

interface BetSelectorProps {
  betAmount: number;
  setBetAmount: (amount: number) => void;
  balance: number;
}

function BetSelector({ betAmount, setBetAmount, balance }: BetSelectorProps) {
  const presetAmounts = [10, 25, 50, 100, 250, 500];

  const adjustBet = (delta: number) => {
    const newAmount = Math.max(1, Math.min(balance, betAmount + delta));
    setBetAmount(newAmount);
  };

  return (
    <div className="bg-white/5 border border-white/10 rounded-lg p-6">
      <h2 className="text-xl font-bold mb-4 uppercase tracking-wider">Select Bet Amount</h2>

      <div className="flex items-center gap-4 mb-4">
        <button
          onClick={() => adjustBet(-10)}
          className="w-12 h-12 bg-white/10 border border-white/20 rounded-lg hover:bg-white/20 transition-all flex items-center justify-center"
        >
          <Minus className="w-5 h-5" />
        </button>

        <div className="flex-1 text-center">
          <input
            type="number"
            value={betAmount}
            onChange={(e) => setBetAmount(Math.max(1, Math.min(balance, parseInt(e.target.value) || 1)))}
            className="w-full bg-black border-2 border-white/20 rounded-lg px-4 py-3 text-3xl font-bold text-center focus:outline-none focus:border-white"
            min="1"
            max={balance}
          />
        </div>

        <button
          onClick={() => adjustBet(10)}
          className="w-12 h-12 bg-white/10 border border-white/20 rounded-lg hover:bg-white/20 transition-all flex items-center justify-center"
        >
          <Plus className="w-5 h-5" />
        </button>
      </div>

      <div className="grid grid-cols-3 md:grid-cols-6 gap-2">
        {presetAmounts.map((amount) => (
          <button
            key={amount}
            onClick={() => setBetAmount(Math.min(amount, balance))}
            disabled={amount > balance}
            className="py-2 px-4 bg-white/10 border border-white/20 rounded-lg hover:bg-white hover:text-black transition-all font-semibold disabled:opacity-30 disabled:cursor-not-allowed disabled:hover:bg-white/10 disabled:hover:text-white"
          >
            ${amount}
          </button>
        ))}
      </div>
    </div>
  );
}

export default BetSelector;
