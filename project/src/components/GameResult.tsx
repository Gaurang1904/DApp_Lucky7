import { Trophy, X } from 'lucide-react';

interface GameResultProps {
  result: {
    roll: number;
    won: boolean;
    payout: number;
  };
}

function GameResult({ result }: GameResultProps) {
  return (
    <div
      className={`p-6 rounded-lg border-2 transition-all ${
        result.won
          ? 'bg-white/10 border-white animate-pulse'
          : 'bg-white/5 border-white/20'
      }`}
    >
      <div className="text-center">
        <div className="flex items-center justify-center gap-3 mb-3">
          {result.won ? (
            <Trophy className="w-8 h-8" />
          ) : (
            <X className="w-8 h-8 text-white/50" />
          )}
          <h3 className="text-3xl font-bold">
            {result.won ? 'YOU WIN!' : 'TRY AGAIN'}
          </h3>
          {result.won && <Trophy className="w-8 h-8" />}
        </div>

        <div className="space-y-2">
          <p className="text-lg">
            Rolled: <span className="font-bold text-2xl">{result.roll}</span>
          </p>
          {result.won && (
            <p className="text-xl font-bold text-white">
              Won: ${result.payout}
            </p>
          )}
        </div>
      </div>
    </div>
  );
}

export default GameResult;
