/**
 * Human-AI Collaboration Interface - Altman Safety Standards
 * 
 * Facilitates productive collaboration between humans and AI systems
 * Emphasizes human agency, AI augmentation, and transparent decision-making
 */

import React, { useState, useEffect } from 'react';
import { 
  Users, 
  Bot, 
  ThumbsUp, 
  ThumbsDown, 
  MessageSquare, 
  CheckCircle,
  AlertTriangle,
  Clock,
  Edit,
  Eye,
  Send,
  Shield,
  Brain,
  UserCheck
} from 'lucide-react';

// Types for collaboration interface
interface CollaborationSession {
  id: string;
  task_description: string;
  ai_suggestion: AISuggestion;
  human_feedback: HumanFeedback[];
  collaboration_status: CollaborationStatus;
  started_at: string;
  updated_at: string;
}

interface AISuggestion {
  id: string;
  content: string;
  confidence: number;
  reasoning: string[];
  alternatives: string[];
  requires_approval: boolean;
  risk_level: 'Standard' | 'Elevated' | 'Critical';
}

interface HumanFeedback {
  id: string;
  type: 'approval' | 'rejection' | 'modification' | 'question';
  content: string;
  timestamp: string;
  human_id: string;
}

type CollaborationStatus = 
  | 'pending_human_review'
  | 'human_approved'
  | 'human_rejected'
  | 'human_modified'
  | 'ai_processing'
  | 'collaboration_complete';

interface HumanAICollaborationProps {
  session: CollaborationSession;
  onApprove: (sessionId: string, feedback?: string) => void;
  onReject: (sessionId: string, reason: string) => void;
  onModify: (sessionId: string, modifications: string) => void;
  onAskQuestion: (sessionId: string, question: string) => void;
  currentUserId: string;
  className?: string;
}

export const HumanAICollaboration: React.FC<HumanAICollaborationProps> = ({
  session,
  onApprove,
  onReject,
  onModify,
  onAskQuestion,
  currentUserId,
  className = ''
}) => {
  const [activeTab, setActiveTab] = useState<'suggestion' | 'feedback' | 'history'>('suggestion');
  const [feedbackText, setFeedbackText] = useState('');
  const [rejectReason, setRejectReason] = useState('');
  const [modifications, setModifications] = useState('');
  const [question, setQuestion] = useState('');
  const [showApprovalDialog, setShowApprovalDialog] = useState(false);
  const [showRejectionDialog, setShowRejectionDialog] = useState(false);
  const [showModificationDialog, setShowModificationDialog] = useState(false);
  const [showQuestionDialog, setShowQuestionDialog] = useState(false);

  const getStatusColor = (status: CollaborationStatus) => {
    switch (status) {
      case 'pending_human_review': return 'text-yellow-600 bg-yellow-50';
      case 'human_approved': return 'text-green-600 bg-green-50';
      case 'human_rejected': return 'text-red-600 bg-red-50';
      case 'human_modified': return 'text-blue-600 bg-blue-50';
      case 'ai_processing': return 'text-purple-600 bg-purple-50';
      case 'collaboration_complete': return 'text-gray-600 bg-gray-50';
    }
  };

  const getStatusIcon = (status: CollaborationStatus) => {
    switch (status) {
      case 'pending_human_review': return <Clock className="w-4 h-4" />;
      case 'human_approved': return <CheckCircle className="w-4 h-4" />;
      case 'human_rejected': return <ThumbsDown className="w-4 h-4" />;
      case 'human_modified': return <Edit className="w-4 h-4" />;
      case 'ai_processing': return <Bot className="w-4 h-4" />;
      case 'collaboration_complete': return <UserCheck className="w-4 h-4" />;
    }
  };

  const getRiskLevelColor = (riskLevel: string) => {
    switch (riskLevel) {
      case 'Standard': return 'text-green-600 bg-green-50';
      case 'Elevated': return 'text-yellow-600 bg-yellow-50';
      case 'Critical': return 'text-red-600 bg-red-50';
      default: return 'text-gray-600 bg-gray-50';
    }
  };

  const handleApprove = () => {
    onApprove(session.id, feedbackText);
    setFeedbackText('');
    setShowApprovalDialog(false);
  };

  const handleReject = () => {
    if (rejectReason.trim()) {
      onReject(session.id, rejectReason);
      setRejectReason('');
      setShowRejectionDialog(false);
    }
  };

  const handleModify = () => {
    if (modifications.trim()) {
      onModify(session.id, modifications);
      setModifications('');
      setShowModificationDialog(false);
    }
  };

  const handleAskQuestion = () => {
    if (question.trim()) {
      onAskQuestion(session.id, question);
      setQuestion('');
      setShowQuestionDialog(false);
    }
  };

  return (
    <div className={`bg-white rounded-xl shadow-lg border border-gray-200 ${className}`}>
      {/* Header */}
      <div className="p-6 border-b border-gray-200">
        <div className="flex items-center justify-between">
          <div className="flex items-center space-x-3">
            <div className="p-2 bg-gradient-to-r from-blue-100 to-purple-100 rounded-lg">
              <Users className="w-6 h-6 text-blue-600" />
            </div>
            <div>
              <h3 className="text-lg font-semibold text-gray-900">Human-AI Collaboration</h3>
              <p className="text-sm text-gray-500">Session ID: {session.id.slice(0, 8)}...</p>
            </div>
          </div>
          <div className="flex items-center space-x-3">
            <div className={`px-3 py-1 rounded-full text-sm font-medium ${getRiskLevelColor(session.ai_suggestion.risk_level)}`}>
              {session.ai_suggestion.risk_level} Risk
            </div>
            <div className={`px-3 py-1 rounded-full text-sm font-medium flex items-center space-x-1 ${getStatusColor(session.collaboration_status)}`}>
              {getStatusIcon(session.collaboration_status)}
              <span>{session.collaboration_status.replace(/_/g, ' ')}</span>
            </div>
          </div>
        </div>
      </div>

      {/* Task Description */}
      <div className="p-6 border-b border-gray-200">
        <h4 className="text-md font-semibold text-gray-900 mb-3">Task Description</h4>
        <div className="bg-gray-50 rounded-lg p-4">
          <p className="text-gray-800">{session.task_description}</p>
        </div>
      </div>

      {/* Tabs */}
      <div className="border-b border-gray-200">
        <nav className="flex space-x-8 px-6">
          {[
            { id: 'suggestion', label: 'AI Suggestion', icon: Bot },
            { id: 'feedback', label: 'Collaboration', icon: MessageSquare },
            { id: 'history', label: 'History', icon: Clock }
          ].map((tab) => (
            <button
              key={tab.id}
              onClick={() => setActiveTab(tab.id as any)}
              className={`py-4 px-1 border-b-2 font-medium text-sm flex items-center space-x-2 ${
                activeTab === tab.id
                  ? 'border-blue-500 text-blue-600'
                  : 'border-transparent text-gray-500 hover:text-gray-700 hover:border-gray-300'
              }`}
            >
              <tab.icon className="w-4 h-4" />
              <span>{tab.label}</span>
            </button>
          ))}
        </nav>
      </div>

      {/* Content */}
      <div className="p-6">
        {activeTab === 'suggestion' && (
          <div className="space-y-6">
            {/* AI Suggestion */}
            <div className="bg-blue-50 rounded-lg p-6 border border-blue-200">
              <div className="flex items-start space-x-3">
                <div className="p-2 bg-blue-100 rounded-lg">
                  <Brain className="w-5 h-5 text-blue-600" />
                </div>
                <div className="flex-1">
                  <div className="flex items-center justify-between mb-3">
                    <h5 className="font-semibold text-blue-900">AI Recommendation</h5>
                    <div className="text-sm font-medium text-blue-700">
                      {Math.round(session.ai_suggestion.confidence * 100)}% confidence
                    </div>
                  </div>
                  <p className="text-blue-800 mb-4">{session.ai_suggestion.content}</p>
                  
                  {/* Reasoning */}
                  {session.ai_suggestion.reasoning.length > 0 && (
                    <div className="mb-4">
                      <h6 className="text-sm font-medium text-blue-900 mb-2">Reasoning:</h6>
                      <ul className="space-y-1">
                        {session.ai_suggestion.reasoning.map((reason, index) => (
                          <li key={index} className="text-sm text-blue-700 flex items-start space-x-2">
                            <span className="w-1 h-1 bg-blue-600 rounded-full mt-2 flex-shrink-0" />
                            <span>{reason}</span>
                          </li>
                        ))}
                      </ul>
                    </div>
                  )}

                  {/* Alternatives */}
                  {session.ai_suggestion.alternatives.length > 0 && (
                    <div className="mb-4">
                      <h6 className="text-sm font-medium text-blue-900 mb-2">Alternative Approaches:</h6>
                      <ul className="space-y-1">
                        {session.ai_suggestion.alternatives.map((alt, index) => (
                          <li key={index} className="text-sm text-blue-700 flex items-start space-x-2">
                            <span className="w-1 h-1 bg-blue-400 rounded-full mt-2 flex-shrink-0" />
                            <span>{alt}</span>
                          </li>
                        ))}
                      </ul>
                    </div>
                  )}

                  {/* Approval Required Notice */}
                  {session.ai_suggestion.requires_approval && (
                    <div className="bg-yellow-100 border border-yellow-300 rounded-lg p-3 mb-4">
                      <div className="flex items-center space-x-2">
                        <Shield className="w-4 h-4 text-yellow-600" />
                        <span className="text-sm font-medium text-yellow-800">Human Approval Required</span>
                      </div>
                      <p className="text-sm text-yellow-700 mt-1">
                        This suggestion requires human review due to its risk level or potential impact.
                      </p>
                    </div>
                  )}
                </div>
              </div>
            </div>

            {/* Action Buttons */}
            {session.collaboration_status === 'pending_human_review' && (
              <div className="flex justify-center space-x-4">
                <button
                  onClick={() => setShowApprovalDialog(true)}
                  className="flex items-center space-x-2 px-6 py-3 bg-green-600 text-white rounded-lg font-medium hover:bg-green-700 transition-colors"
                >
                  <ThumbsUp className="w-4 h-4" />
                  <span>Approve</span>
                </button>
                <button
                  onClick={() => setShowModificationDialog(true)}
                  className="flex items-center space-x-2 px-6 py-3 bg-blue-600 text-white rounded-lg font-medium hover:bg-blue-700 transition-colors"
                >
                  <Edit className="w-4 h-4" />
                  <span>Modify</span>
                </button>
                <button
                  onClick={() => setShowQuestionDialog(true)}
                  className="flex items-center space-x-2 px-6 py-3 bg-purple-600 text-white rounded-lg font-medium hover:bg-purple-700 transition-colors"
                >
                  <MessageSquare className="w-4 h-4" />
                  <span>Ask Question</span>
                </button>
                <button
                  onClick={() => setShowRejectionDialog(true)}
                  className="flex items-center space-x-2 px-6 py-3 bg-red-600 text-white rounded-lg font-medium hover:bg-red-700 transition-colors"
                >
                  <ThumbsDown className="w-4 h-4" />
                  <span>Reject</span>
                </button>
              </div>
            )}
          </div>
        )}

        {activeTab === 'feedback' && (
          <div className="space-y-4">
            <h5 className="font-semibold text-gray-900">Collaboration Timeline</h5>
            {session.human_feedback.length === 0 ? (
              <p className="text-gray-500 text-center py-8">No feedback yet. Be the first to collaborate!</p>
            ) : (
              <div className="space-y-4">
                {session.human_feedback.map((feedback) => (
                  <div key={feedback.id} className="bg-gray-50 rounded-lg p-4">
                    <div className="flex items-center justify-between mb-2">
                      <div className="flex items-center space-x-2">
                        <Users className="w-4 h-4 text-gray-600" />
                        <span className="text-sm font-medium text-gray-900">Human #{feedback.human_id.slice(0, 6)}</span>
                        <span className={`px-2 py-1 rounded text-xs font-medium ${
                          feedback.type === 'approval' ? 'bg-green-100 text-green-700' :
                          feedback.type === 'rejection' ? 'bg-red-100 text-red-700' :
                          feedback.type === 'modification' ? 'bg-blue-100 text-blue-700' :
                          'bg-purple-100 text-purple-700'
                        }`}>
                          {feedback.type}
                        </span>
                      </div>
                      <span className="text-xs text-gray-500">
                        {new Date(feedback.timestamp).toLocaleString()}
                      </span>
                    </div>
                    <p className="text-gray-800">{feedback.content}</p>
                  </div>
                ))}
              </div>
            )}
          </div>
        )}

        {activeTab === 'history' && (
          <div className="space-y-4">
            <h5 className="font-semibold text-gray-900">Session History</h5>
            <div className="space-y-3">
              <div className="flex items-center space-x-3 text-sm">
                <div className="w-2 h-2 bg-blue-500 rounded-full" />
                <span className="text-gray-600">Session started</span>
                <span className="text-gray-500">{new Date(session.started_at).toLocaleString()}</span>
              </div>
              <div className="flex items-center space-x-3 text-sm">
                <div className="w-2 h-2 bg-green-500 rounded-full" />
                <span className="text-gray-600">AI suggestion generated</span>
                <span className="text-gray-500">Confidence: {Math.round(session.ai_suggestion.confidence * 100)}%</span>
              </div>
              {session.human_feedback.map((feedback, index) => (
                <div key={feedback.id} className="flex items-center space-x-3 text-sm">
                  <div className="w-2 h-2 bg-purple-500 rounded-full" />
                  <span className="text-gray-600">Human {feedback.type}</span>
                  <span className="text-gray-500">{new Date(feedback.timestamp).toLocaleString()}</span>
                </div>
              ))}
              <div className="flex items-center space-x-3 text-sm">
                <div className="w-2 h-2 bg-gray-400 rounded-full" />
                <span className="text-gray-600">Last updated</span>
                <span className="text-gray-500">{new Date(session.updated_at).toLocaleString()}</span>
              </div>
            </div>
          </div>
        )}
      </div>

      {/* Approval Dialog */}
      {showApprovalDialog && (
        <div className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50">
          <div className="bg-white rounded-xl p-6 max-w-md w-full mx-4">
            <h3 className="text-lg font-semibold text-gray-900 mb-4">Approve AI Suggestion</h3>
            <textarea
              value={feedbackText}
              onChange={(e) => setFeedbackText(e.target.value)}
              placeholder="Optional: Add feedback or comments..."
              className="w-full p-3 border border-gray-300 rounded-lg resize-none"
              rows={3}
            />
            <div className="flex justify-end space-x-3 mt-4">
              <button
                onClick={() => setShowApprovalDialog(false)}
                className="px-4 py-2 text-gray-600 hover:text-gray-800"
              >
                Cancel
              </button>
              <button
                onClick={handleApprove}
                className="px-4 py-2 bg-green-600 text-white rounded-lg hover:bg-green-700"
              >
                Approve
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Rejection Dialog */}
      {showRejectionDialog && (
        <div className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50">
          <div className="bg-white rounded-xl p-6 max-w-md w-full mx-4">
            <h3 className="text-lg font-semibold text-gray-900 mb-4">Reject AI Suggestion</h3>
            <textarea
              value={rejectReason}
              onChange={(e) => setRejectReason(e.target.value)}
              placeholder="Please explain why you're rejecting this suggestion..."
              className="w-full p-3 border border-gray-300 rounded-lg resize-none"
              rows={3}
              required
            />
            <div className="flex justify-end space-x-3 mt-4">
              <button
                onClick={() => setShowRejectionDialog(false)}
                className="px-4 py-2 text-gray-600 hover:text-gray-800"
              >
                Cancel
              </button>
              <button
                onClick={handleReject}
                disabled={!rejectReason.trim()}
                className="px-4 py-2 bg-red-600 text-white rounded-lg hover:bg-red-700 disabled:opacity-50"
              >
                Reject
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Modification Dialog */}
      {showModificationDialog && (
        <div className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50">
          <div className="bg-white rounded-xl p-6 max-w-md w-full mx-4">
            <h3 className="text-lg font-semibold text-gray-900 mb-4">Modify AI Suggestion</h3>
            <textarea
              value={modifications}
              onChange={(e) => setModifications(e.target.value)}
              placeholder="Describe your modifications to the AI suggestion..."
              className="w-full p-3 border border-gray-300 rounded-lg resize-none"
              rows={4}
              required
            />
            <div className="flex justify-end space-x-3 mt-4">
              <button
                onClick={() => setShowModificationDialog(false)}
                className="px-4 py-2 text-gray-600 hover:text-gray-800"
              >
                Cancel
              </button>
              <button
                onClick={handleModify}
                disabled={!modifications.trim()}
                className="px-4 py-2 bg-blue-600 text-white rounded-lg hover:bg-blue-700 disabled:opacity-50"
              >
                Submit Modifications
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Question Dialog */}
      {showQuestionDialog && (
        <div className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50">
          <div className="bg-white rounded-xl p-6 max-w-md w-full mx-4">
            <h3 className="text-lg font-semibold text-gray-900 mb-4">Ask AI a Question</h3>
            <textarea
              value={question}
              onChange={(e) => setQuestion(e.target.value)}
              placeholder="What would you like to know about this suggestion?"
              className="w-full p-3 border border-gray-300 rounded-lg resize-none"
              rows={3}
              required
            />
            <div className="flex justify-end space-x-3 mt-4">
              <button
                onClick={() => setShowQuestionDialog(false)}
                className="px-4 py-2 text-gray-600 hover:text-gray-800"
              >
                Cancel
              </button>
              <button
                onClick={handleAskQuestion}
                disabled={!question.trim()}
                className="px-4 py-2 bg-purple-600 text-white rounded-lg hover:bg-purple-700 disabled:opacity-50"
              >
                Ask Question
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};

export default HumanAICollaboration;