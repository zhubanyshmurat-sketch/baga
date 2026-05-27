import React, { useState, useEffect } from 'react';
import { Moon, Sun, Clock, Calendar, BarChart2, Bell, User, Settings, Plus, X, Trash2, Zap } from 'lucide-react';
import { subMinutes, format, parse } from 'date-fns';
import './App.css';

function App() {
  const [activeTab, setActiveTab] = useState('schedule');
  const [currentTime, setCurrentTime] = useState(new Date());

  // Dynamic state for classes
  const [classes, setClasses] = useState([
    { id: 1, time: '09:00', title: 'Advanced Calculus', desc: 'Room 302 • Lecture' },
    { id: 2, time: '11:30', title: 'Computer Science', desc: 'Lab 4 • Practice' },
  ]);

  const [showAddClass, setShowAddClass] = useState(false);
  const [newClass, setNewClass] = useState({ time: '08:00', title: '', desc: '' });
  
  // By default, the student needs 90 minutes to get ready before the first class
  const [prepTimeMinutes, setPrepTimeMinutes] = useState(90);
  
  // User can manually override the smart wake time
  const [customWakeTime, setCustomWakeTime] = useState(null);

  // Update current time every minute
  useEffect(() => {
    const timer = setInterval(() => {
      setCurrentTime(new Date());
    }, 60000);
    return () => clearInterval(timer);
  }, []);

  // Sort classes by time
  const sortedClasses = [...classes].sort((a, b) => a.time.localeCompare(b.time));

  // Intelligent Wake Up Time Calculation
  const calculateSmartWakeTime = () => {
    if (sortedClasses.length === 0) return '08:00';
    
    const earliestClass = sortedClasses[0];
    const [hours, minutes] = earliestClass.time.split(':');
    const classTime = new Date();
    classTime.setHours(parseInt(hours, 10));
    classTime.setMinutes(parseInt(minutes, 10));
    
    const wakeDate = subMinutes(classTime, prepTimeMinutes);
    return format(wakeDate, 'HH:mm');
  };

  const smartWakeTime = calculateSmartWakeTime();
  const currentWakeTime = customWakeTime !== null ? customWakeTime : smartWakeTime;

  const handleAddClass = () => {
    if (!newClass.title) return;
    setClasses([...classes, { ...newClass, id: Date.now() }]);
    setShowAddClass(false);
    setNewClass({ time: '08:00', title: '', desc: '' });
  };

  const removeClass = (id) => {
    setClasses(classes.filter(c => c.id !== id));
  };

  const calculateBedtimes = (wakeUpTimeStr) => {
    if (!wakeUpTimeStr || !wakeUpTimeStr.includes(':')) return [];
    
    const [hours, minutes] = wakeUpTimeStr.split(':');
    const wakeDate = new Date();
    wakeDate.setHours(parseInt(hours, 10));
    wakeDate.setMinutes(parseInt(minutes, 10));

    if (wakeDate < new Date()) {
      wakeDate.setDate(wakeDate.getDate() + 1);
    }

    const bedtimes = [];
    for (let cycles = 6; cycles >= 3; cycles--) {
      // 90 mins * cycles + 15 mins falling asleep
      const bedTimeDate = subMinutes(wakeDate, cycles * 90 + 15);
      bedtimes.push({
        time: format(bedTimeDate, 'HH:mm'),
        cycles: cycles,
        duration: `${(cycles * 90) / 60}h`
      });
    }
    return bedtimes;
  };

  const bedtimes = calculateBedtimes(currentWakeTime);

  return (
    <div className="app-container">
      {/* Header */}
      <header className="header">
        <h1>SleepCycle AI</h1>
        <div className="user-profile">
          <User size={20} color="var(--text-primary)" />
        </div>
      </header>

      {/* ALARM TAB */}
      {activeTab === 'alarm' && (
        <div className="tab-content fade-in">
          <div className="glass-panel main-card">
            <Moon size={32} color="var(--accent-primary)" />
            <div className="time-display">{format(currentTime, 'HH:mm')}</div>
            
            <div className="status-badge">
              <Sun size={14} /> Wake up at {currentWakeTime}
            </div>

            {customWakeTime === null && sortedClasses.length > 0 && (
              <div className="smart-indicator" style={{ marginTop: '12px' }}>
                <Zap size={14} /> AI Calculated from first class
              </div>
            )}

            <div style={{ width: '100%', marginTop: '32px', textAlign: 'left' }}>
              <div className="section-title">
                <Bell size={18} /> Manual Override
              </div>
              <input 
                type="time" 
                value={currentWakeTime}
                onChange={(e) => setCustomWakeTime(e.target.value)}
              />
              {customWakeTime !== null && (
                <button 
                  onClick={() => setCustomWakeTime(null)}
                  style={{ background: 'transparent', border: 'none', color: 'var(--accent-secondary)', fontSize: '14px', marginTop: '8px', cursor: 'pointer' }}
                >
                  Reset to Smart Wake Time
                </button>
              )}
            </div>
          </div>

          <div className="section-title" style={{ marginTop: '24px' }}>
            <Clock size={18} /> Optimal Bedtimes
          </div>
          <div className="cycles-grid">
            {bedtimes.map((bt, index) => (
              <div className={`cycle-item ${index === 0 ? 'selected' : ''}`} key={index}>
                <div className="cycle-time">{bt.time}</div>
                <div className="cycle-label">Fall asleep</div>
                <div className="cycle-count">{bt.cycles} Cycles ({bt.duration})</div>
              </div>
            ))}
          </div>

          <button className="glass-button action-btn" onClick={() => alert("Smart Alarm activated! It will track your sleep phases using your microphone or smartwatch.")}>
            Set Smart Alarm
          </button>
        </div>
      )}

      {/* SCHEDULE TAB */}
      {activeTab === 'schedule' && (
        <div className="tab-content fade-in">
          <div className="glass-panel schedule-card">
            <div className="section-title" style={{ marginBottom: '24px' }}>
              <Calendar size={18} /> Tomorrow's Classes
            </div>
            
            {sortedClasses.length === 0 ? (
              <p style={{ color: 'var(--text-secondary)', textAlign: 'center', margin: '24px 0' }}>No classes scheduled yet.</p>
            ) : (
              sortedClasses.map(cls => (
                <div className="schedule-item" key={cls.id}>
                  <div className="schedule-time">{cls.time}</div>
                  <div className="schedule-info">
                    <h4>{cls.title}</h4>
                    <p>{cls.desc}</p>
                  </div>
                  <button className="remove-btn" onClick={() => removeClass(cls.id)}>
                    <Trash2 size={18} />
                  </button>
                </div>
              ))
            )}

            <button 
              className="glass-button action-btn" 
              style={{ marginTop: '24px', display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '8px' }}
              onClick={() => setShowAddClass(true)}
            >
              <Plus size={20} /> Add Class
            </button>
          </div>
        </div>
      )}

      {/* STATS TAB */}
      {activeTab === 'stats' && (
        <div className="tab-content fade-in">
          <div className="glass-panel schedule-card" style={{ textAlign: 'center' }}>
            <BarChart2 size={48} color="var(--accent-primary)" style={{ margin: '20px auto' }} />
            <h3 style={{ marginBottom: '12px' }}>AI Sleep Analysis</h3>
            <p style={{ color: 'var(--text-secondary)', fontSize: '14px', lineHeight: '1.6' }}>
              Your average sleep duration this week is 7h 15m. 
              The AI suggests going to bed around {bedtimes[1]?.time || '23:30'} to maximize your REM sleep cycles and improve your focus for your {sortedClasses[0]?.title || 'morning'} class.
            </p>
          </div>
        </div>
      )}

      {/* Add Class Modal */}
      {showAddClass && (
        <div className="modal-overlay">
          <div className="glass-panel modal-content">
            <div className="section-title" style={{ marginBottom: '24px', justifyContent: 'space-between' }}>
              Add New Class
              <button className="remove-btn" onClick={() => setShowAddClass(false)}>
                <X size={20} />
              </button>
            </div>
            
            <label className="form-label">Time</label>
            <input 
              type="time" 
              value={newClass.time}
              onChange={e => setNewClass({...newClass, time: e.target.value})}
              className="form-input"
            />
            
            <label className="form-label">Subject</label>
            <input 
              type="text" 
              placeholder="e.g. History" 
              value={newClass.title}
              onChange={e => setNewClass({...newClass, title: e.target.value})}
              className="form-input"
            />
            
            <label className="form-label">Location / Details</label>
            <input 
              type="text" 
              placeholder="e.g. Room 101" 
              value={newClass.desc}
              onChange={e => setNewClass({...newClass, desc: e.target.value})}
              className="form-input"
            />
            
            <div style={{ display: 'flex', gap: '12px', marginTop: '32px' }}>
              <button 
                className="glass-button action-btn" 
                style={{ marginTop: 0, flex: 1, background: 'transparent', border: '1px solid var(--glass-border)', boxShadow: 'none' }}
                onClick={() => setShowAddClass(false)}
              >
                Cancel
              </button>
              <button 
                className="glass-button action-btn" 
                style={{ marginTop: 0, flex: 1 }}
                onClick={handleAddClass}
              >
                Save
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Bottom Navigation */}
      <nav className="glass-panel nav-bar">
        <div className={`nav-item ${activeTab === 'alarm' ? 'active' : ''}`} onClick={() => setActiveTab('alarm')}>
          <Clock size={24} />
          <div className="nav-indicator"></div>
        </div>
        <div className={`nav-item ${activeTab === 'schedule' ? 'active' : ''}`} onClick={() => setActiveTab('schedule')}>
          <Calendar size={24} />
          <div className="nav-indicator"></div>
        </div>
        <div className={`nav-item ${activeTab === 'stats' ? 'active' : ''}`} onClick={() => setActiveTab('stats')}>
          <BarChart2 size={24} />
          <div className="nav-indicator"></div>
        </div>
      </nav>
    </div>
  );
}

export default App;
