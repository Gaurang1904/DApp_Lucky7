import { Sparkles } from 'lucide-react';

type BetType = 'even' | 'odd' | 'seven' | number;

interface NumberGridProps {
  selectedBet: BetType | null;
  setSelectedBet: (bet: BetType) => void;
  disabled: boolean;
}

function NumberGrid({ selectedBet, setSelectedBet, disabled }: NumberGridProps) {
  const numbers = [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];

  const getBetInfo = (bet: BetType) => {
    if (bet === 'even' || bet === 'odd') return '2x';
    if (bet === 'seven') return '7x';
    return '4x';
  };

  return (
    <div className="bg-white/5 border border-white/10 rounded-lg p-6">
      <h2 className="text-xl font-bold mb-4 uppercase tracking-wider">Choose Your Bet</h2>

      <div className="grid md:grid-cols-2 gap-4 mb-4">
        <button
          onClick={() => setSelectedBet('even')}
          disabled={disabled}
          className={`p-6 rounded-lg border-2 transition-all font-bold text-lg ${
            selectedBet === 'even'
              ? 'bg-white text-black border-white'
              : 'bg-white/5 border-white/20 hover:bg-white/10 hover:border-white/40'
          } disabled:opacity-30 disabled:cursor-not-allowed`}
        >
          <div className="text-2xl mb-1">EVEN</div>
          <div className="text-sm opacity-70">Payout: 2x</div>
        </button>

        <button
          onClick={() => setSelectedBet('odd')}
          disabled={disabled}
          className={`p-6 rounded-lg border-2 transition-all font-bold text-lg ${
            selectedBet === 'odd'
              ? 'bg-white text-black border-white'
              : 'bg-white/5 border-white/20 hover:bg-white/10 hover:border-white/40'
          } disabled:opacity-30 disabled:cursor-not-allowed`}
        >
          <div className="text-2xl mb-1">ODD</div>
          <div className="text-sm opacity-70">Payout: 2x</div>
        </button>
      </div>

      <div className="mb-4">
        <button
          onClick={() => setSelectedBet('seven')}
          disabled={disabled}
          className={`w-full p-6 rounded-lg border-2 transition-all font-bold text-lg ${
            selectedBet === 'seven'
              ? 'bg-white text-black border-white'
              : 'bg-white/5 border-white/20 hover:bg-white/10 hover:border-white/40'
          } disabled:opacity-30 disabled:cursor-not-allowed`}
        >
          <div className="flex items-center justify-center gap-3">
            <Sparkles className="w-6 h-6" />
            <div className="text-3xl">LUCKY 7</div>
            <Sparkles className="w-6 h-6" />
          </div>
          <div className="text-sm opacity-70 mt-1">Payout: 7x</div>
        </button>
      </div>

      <div>
        <h3 className="text-sm font-semibold mb-3 text-white/60 uppercase tracking-wider">
          Specific Numbers (4x Payout)
        </h3>
        <div className="grid grid-cols-6 gap-2">
          {numbers.map((num) => (
            <button
              key={num}
              onClick={() => setSelectedBet(num)}
              disabled={disabled}
              className={`aspect-square rounded-lg border-2 transition-all font-bold text-xl ${
                selectedBet === num
                  ? 'bg-white text-black border-white'
                  : num === 7
                  ? 'bg-white/10 border-white/30 hover:bg-white/20 hover:border-white/50'
                  : 'bg-white/5 border-white/20 hover:bg-white/10 hover:border-white/40'
              } disabled:opacity-30 disabled:cursor-not-allowed`}
            >
              {num}
            </button>
          ))}
        </div>
      </div>

      {selectedBet !== null && (
        <div className="mt-4 p-4 bg-white/10 border border-white/20 rounded-lg text-center">
          <p className="text-sm text-white/60">Selected Bet:</p>
          <p className="text-xl font-bold">
            {typeof selectedBet === 'string'
              ? selectedBet.toUpperCase()
              : `Number ${selectedBet}`}
            <span className="text-white/60 ml-2">({getBetInfo(selectedBet)})</span>
          </p>
        </div>
      )}
    </div>
  );
}

export default NumberGrid;
