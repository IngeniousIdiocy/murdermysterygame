import { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useGame } from '../context/GameContext';
import ConfirmDialog from '../components/ConfirmDialog';
import './Home.css';

function Home() {
  const { state, dispatch } = useGame();
  const navigate = useNavigate();
  const [showConfirm, setShowConfirm] = useState(false);

  const hasSavedGame = state.mysteryId !== null;

  // Format mystery ID for display (e.g., "blackwood-manor" -> "Blackwood Manor")
  const formatMysteryName = (id) => {
    if (!id) return '';
    return id
      .split('-')
      .map((word) => word.charAt(0).toUpperCase() + word.slice(1))
      .join(' ');
  };

  const handleNewGameClick = () => {
    if (hasSavedGame) {
      setShowConfirm(true);
    } else {
      navigate('/select');
    }
  };

  const handleConfirmNewGame = () => {
    dispatch({ type: 'RESET_GAME' });
    setShowConfirm(false);
    navigate('/select');
  };

  return (
    <div className="home-page">
      <div className="home-content">
        <h1>Murder Mystery</h1>
        <p className="tagline">Interrogate suspects. Gather clues. Solve the crime.</p>

        <div className="home-actions">
          {hasSavedGame && (
            <>
              <div className="saved-game-info">
                <span className="saved-game-label">Saved Game:</span>
                <span className="saved-game-name">{formatMysteryName(state.mysteryId)}</span>
                <span className="saved-game-progress">
                  {state.discoveredClues.length} clues | {state.talkedToCharacters.length} interviews
                </span>
              </div>
              <Link to={`/game/${state.mysteryId}`} className="btn btn-primary btn-large">
                Resume Game
              </Link>
            </>
          )}

          <button
            className="btn btn-secondary btn-large"
            onClick={handleNewGameClick}
          >
            {hasSavedGame ? 'New Game' : 'Start Game'}
          </button>
        </div>

        <div className="home-features">
          <div className="feature">
            <span className="feature-icon">🔍</span>
            <h3>Investigate</h3>
            <p>Explore locations and discover clues</p>
          </div>
          <div className="feature">
            <span className="feature-icon">💬</span>
            <h3>Interrogate</h3>
            <p>Question suspects with free-form conversation</p>
          </div>
          <div className="feature">
            <span className="feature-icon">⚖️</span>
            <h3>Accuse</h3>
            <p>Name the killer and explain their motive</p>
          </div>
        </div>
      </div>

      {showConfirm && (
        <ConfirmDialog
          title="Start New Game?"
          message="Your current progress will be lost. This cannot be undone."
          confirmText="New Game"
          cancelText="Cancel"
          onConfirm={handleConfirmNewGame}
          onCancel={() => setShowConfirm(false)}
          danger
        />
      )}
    </div>
  );
}

export default Home;
