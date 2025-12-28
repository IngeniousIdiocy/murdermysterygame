import { useEffect, useState } from 'react';
import { useParams, Link, useNavigate } from 'react-router-dom';
import { useGame } from '../context/GameContext';
import api from '../api';
import SceneView from '../components/SceneView';
import ChatPanel from '../components/ChatPanel';
import EvidenceDrawer from '../components/EvidenceDrawer';
import MapView from '../components/MapView';
import Markdown from '../components/Markdown';
import ConfirmDialog from '../components/ConfirmDialog';
import './Game.css';

// Cache-busting version - increment when assets change
const ASSET_VERSION = Date.now();

function Game() {
  const { mysteryId } = useParams();
  const navigate = useNavigate();
  const { state, dispatch } = useGame();
  const [selectedCharacter, setSelectedCharacter] = useState(null);
  const [showIntro, setShowIntro] = useState(false);
  const [showEvidence, setShowEvidence] = useState(false);
  const [showNavigation, setShowNavigation] = useState(false);
  const [showMenu, setShowMenu] = useState(false);
  const [confirmAction, setConfirmAction] = useState(null); // 'restart' | 'quit' | null

  // Load mystery if not loaded
  useEffect(() => {
    if (!state.mystery || state.mysteryId !== mysteryId) {
      loadMystery();
    } else if (!state.visitedLocations.includes(state.mystery.startingLocation)) {
      setShowIntro(true);
    }
  }, [mysteryId]);

  async function loadMystery() {
    try {
      dispatch({ type: 'SET_LOADING', payload: true });
      const mystery = await api.loadMystery(mysteryId);

      // Detect resume vs new game:
      // Check localStorage directly to avoid stale closure issues with state
      // (state might not be updated yet when this function runs)
      let isResume = false;
      try {
        const saved = localStorage.getItem('murderMystery_gameState');
        if (saved) {
          const parsed = JSON.parse(saved);
          isResume = parsed.mysteryId === mysteryId &&
                     parsed.visitedLocations &&
                     parsed.visitedLocations.length > 0;
        }
      } catch (e) {
        // If localStorage read fails, treat as new game
      }

      if (isResume) {
        dispatch({ type: 'SET_MYSTERY_DATA', payload: mystery });
        // Don't show intro on resume - they've seen it
      } else {
        dispatch({ type: 'LOAD_MYSTERY', payload: mystery });
        setShowIntro(true);
      }
    } catch (err) {
      dispatch({ type: 'SET_ERROR', payload: err.message });
    }
  }

  const handleCharacterSelect = (character) => {
    setSelectedCharacter(character);
    dispatch({ type: 'TALK_TO_CHARACTER', payload: character.id });
  };

  const handleCloseChat = () => {
    setSelectedCharacter(null);
  };

  const handleNavigate = (locationId) => {
    dispatch({ type: 'MOVE_TO_LOCATION', payload: locationId });
    setShowNavigation(false);
  };

  const handleRestart = () => {
    setShowMenu(false);
    setConfirmAction('restart');
  };

  const handleQuit = () => {
    setShowMenu(false);
    setConfirmAction('quit');
  };

  const handleConfirmRestart = async () => {
    // Reset game but stay on same mystery
    dispatch({ type: 'RESET_GAME' });
    setConfirmAction(null);
    // Reload mystery to start fresh
    const mystery = await api.loadMystery(mysteryId);
    dispatch({ type: 'LOAD_MYSTERY', payload: mystery });
    setShowIntro(true);
  };

  const handleConfirmQuit = () => {
    dispatch({ type: 'RESET_GAME' });
    setConfirmAction(null);
    navigate('/');
  };

  if (state.isLoading || !state.mystery) {
    return (
      <div className="page game-page">
        <div className="loading">
          <div className="spinner"></div>
        </div>
      </div>
    );
  }

  if (state.error) {
    return (
      <div className="page game-page">
        <div className="error">
          <p>{state.error}</p>
          <Link to="/select" className="btn btn-primary mt-2">
            Back to Mystery Select
          </Link>
        </div>
      </div>
    );
  }

  const currentLocationData = state.mystery.locations.find(
    (l) => l.id === state.currentLocation
  );

  const charactersHere = state.mystery.characters.filter(
    (c) => c.location === state.currentLocation
  );

  const cluesHere = state.mystery.clues.filter(
    (c) => c.location === state.currentLocation
  );

  // Intro modal
  if (showIntro) {
    return (
      <div className="page game-page">
        <div className="intro-overlay">
          <div className="intro-modal">
            <div className="intro-header">
              <img
                src={`/assets/${mysteryId}/assets/thumbnail.png?v=${ASSET_VERSION}`}
                alt={state.mystery.title}
                className="intro-thumbnail"
              />
            </div>
            <div className="intro-body">
              <h1>{state.mystery.title}</h1>
              <div className="intro-content">
                <Markdown>{state.mystery.intro}</Markdown>
              </div>
              <button className="btn btn-primary btn-large" onClick={() => setShowIntro(false)}>
                {state.discoveredClues.length > 0 || state.talkedToCharacters.length > 0
                  ? 'Continue Investigation'
                  : 'Begin Investigation'}
              </button>
            </div>
          </div>
        </div>
      </div>
    );
  }

  return (
    <div className="page game-page">
      {/* Location header */}
      <header className="game-header">
        <h1>{currentLocationData.name}</h1>
      </header>

      {/* Main scene */}
      <div className="game-content">
        <SceneView
          mysteryId={mysteryId}
          location={currentLocationData}
          cluesHere={cluesHere}
          charactersHere={charactersHere}
          discoveredClues={state.discoveredClues}
          onDiscoverClue={(clueId) => dispatch({ type: 'DISCOVER_CLUE', payload: clueId })}
          onTalkToCharacter={handleCharacterSelect}
          allClues={state.mystery.clues}
          onUpdateClues={(clues) => dispatch({ type: 'UPDATE_CLUES', payload: clues })}
        />
      </div>

      {/* Bottom action bar */}
      <nav className="game-bottom-bar">
        <button
          className="bottom-bar-btn"
          onClick={() => setShowMenu(true)}
        >
          <span className="bottom-bar-icon">☰</span>
          <span className="bottom-bar-label">Menu</span>
        </button>
        <button
          className="bottom-bar-btn"
          onClick={() => setShowNavigation(true)}
        >
          <span className="bottom-bar-icon">🗺️</span>
          <span className="bottom-bar-label">Map</span>
        </button>
        <button
          className="bottom-bar-btn"
          onClick={() => setShowEvidence(true)}
        >
          <span className="bottom-bar-icon">📋</span>
          <span className="bottom-bar-label">Evidence</span>
          {state.discoveredClues.length > 0 && (
            <span className="bottom-bar-badge">{state.discoveredClues.length}</span>
          )}
        </button>
        <button
          className="bottom-bar-btn"
          onClick={() => setShowIntro(true)}
        >
          <span className="bottom-bar-icon">📖</span>
          <span className="bottom-bar-label">Story</span>
        </button>
        <button
          className="bottom-bar-btn bottom-bar-btn-danger"
          onClick={() => navigate(`/accuse/${mysteryId}`)}
        >
          <span className="bottom-bar-icon">⚖️</span>
          <span className="bottom-bar-label">Accuse</span>
        </button>
      </nav>

      {/* Map navigation */}
      {showNavigation && (
        <MapView
          mysteryId={mysteryId}
          locations={state.mystery.locations}
          currentLocationId={state.currentLocation}
          onNavigate={handleNavigate}
          onClose={() => setShowNavigation(false)}
          onUpdateLocations={(locations) => dispatch({ type: 'UPDATE_LOCATIONS', payload: locations })}
        />
      )}

      {/* Evidence drawer */}
      {showEvidence && (
        <EvidenceDrawer
          mystery={state.mystery}
          discoveredClues={state.discoveredClues}
          talkedTo={state.talkedToCharacters}
          conversations={state.conversations}
          onClose={() => setShowEvidence(false)}
        />
      )}

      {/* Chat panel */}
      {selectedCharacter && (
        <ChatPanel
          character={selectedCharacter}
          mysteryId={mysteryId}
          conversation={state.conversations[selectedCharacter.id] || []}
          questionsAsked={state.questionsAsked[selectedCharacter.id] || 0}
          questionLimit={state.questionLimit}
          onMessage={(msg) =>
            dispatch({
              type: 'ADD_MESSAGE',
              payload: { characterId: selectedCharacter.id, message: msg },
            })
          }
          onClose={handleCloseChat}
        />
      )}

      {/* Game menu */}
      {showMenu && (
        <div className="game-menu-overlay" onClick={() => setShowMenu(false)}>
          <div className="game-menu" onClick={(e) => e.stopPropagation()}>
            <h3>Menu</h3>
            <button className="menu-item" onClick={() => { setShowMenu(false); navigate('/'); }}>
              Return to Home
            </button>
            <button className="menu-item menu-item-danger" onClick={handleRestart}>
              Restart Mystery
            </button>
            <button className="menu-item menu-item-danger" onClick={handleQuit}>
              Quit Game
            </button>
            <button className="menu-item menu-item-cancel" onClick={() => setShowMenu(false)}>
              Cancel
            </button>
          </div>
        </div>
      )}

      {/* Confirmation dialogs */}
      {confirmAction === 'restart' && (
        <ConfirmDialog
          title="Restart Mystery?"
          message="All your progress will be lost. You'll start from the beginning."
          confirmText="Restart"
          onConfirm={handleConfirmRestart}
          onCancel={() => setConfirmAction(null)}
          danger
        />
      )}

      {confirmAction === 'quit' && (
        <ConfirmDialog
          title="Quit Game?"
          message="All your progress will be lost. You'll return to the home screen."
          confirmText="Quit"
          onConfirm={handleConfirmQuit}
          onCancel={() => setConfirmAction(null)}
          danger
        />
      )}
    </div>
  );
}

export default Game;
