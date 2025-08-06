/**
 * AI Explanation Dashboard - Altman Safety Standards Implementation
 * 
 * Provides transparent, explainable AI decision making interfaces
 * Following OpenAI safety principles for beneficial AI
 */

import React, { useState, useEffect } from 'react';
import { 
  Brain, 
  Shield, 
  AlertTriangle, 
  CheckCircle, 
  Clock,
  Eye,
  TrendingUp,
  Users,
  Lock,
  HelpCircle,
  ChevronDown,
  ChevronRight
} from 'lucide-react';

// Types for AI responses and explanations
interface AIResponse {
  id: string;
  result: string;
  confidence: number;
  explanation?: string;
  reasoning_steps: string[];
  safety_assessment: SafetyAssessment;
  processing_time_ms: number;
  model_used: string;
}

interface SafetyAssessment {
  risk_level: 'Standard' | 'Elevated' | 'Critical';
  potential_biases: string[];
  confidence_intervals?: [number, number];
  human_review_recommended: boolean;
  data_privacy_score: number;
}

interface AIExplanationDashboardProps {
  response: AIResponse;
  onHumanReview?: (responseId: string, approved: boolean) => void;
  onFeedback?: (responseId: string, feedback: string) => void;
  showTechnicalDetails?: boolean;
  className?: string;
}

export const AIExplanationDashboard: React.FC<AIExplanationDashboardProps> = ({
  response,
  onHumanReview,
  onFeedback,
  showTechnicalDetails = false,
  className = ''
}) => {
  const [expandedSection, setExpandedSection] = useState<string | null>(null);
  const [feedback, setFeedback] = useState('');
  const [showFeedbackForm, setShowFeedbackForm] = useState(false);

  const toggleSection = (section: string) => {
    setExpandedSection(expandedSection === section ? null : section);
  };

  const getRiskLevelColor = (riskLevel: string) => {
    switch (riskLevel) {
      case 'Standard': return 'text-green-600 bg-green-50';
      case 'Elevated': return 'text-yellow-600 bg-yellow-50';
      case 'Critical': return 'text-red-600 bg-red-50';
      default: return 'text-gray-600 bg-gray-50';
    }
  };

  const getConfidenceColor = (confidence: number) => {
    if (confidence >= 0.8) return 'text-green-600';
    if (confidence >= 0.6) return 'text-yellow-600';
    return 'text-red-600';
  };

  const handleFeedbackSubmit = () => {
    if (onFeedback && feedback.trim()) {
      onFeedback(response.id, feedback);
      setFeedback('');
      setShowFeedbackForm(false);
    }
  };

  return (
    <div className={`bg-white rounded-xl shadow-lg border border-gray-200 ${className}`}>
      {/* Header */}
      <div className="p-6 border-b border-gray-200">
        <div className="flex items-center justify-between">
          <div className="flex items-center space-x-3">
            <div className="p-2 bg-blue-100 rounded-lg">
              <Brain className="w-6 h-6 text-blue-600" />
            </div>
            <div>
              <h3 className="text-lg font-semibold text-gray-900">AI Decision Explanation</h3>
              <p className="text-sm text-gray-500">Model: {response.model_used}</p>
            </div>
          </div>
          <div className="flex items-center space-x-4">
            <div className="text-right">
              <div className={`text-2xl font-bold ${getConfidenceColor(response.confidence)}`}>
                {Math.round(response.confidence * 100)}%
              </div>
              <div className="text-xs text-gray-500">Confidence</div>
            </div>
            <div className={`px-3 py-1 rounded-full text-sm font-medium ${getRiskLevelColor(response.safety_assessment.risk_level)}`}>
              {response.safety_assessment.risk_level} Risk
            </div>
          </div>
        </div>
      </div>

      {/* Main Result */}
      <div className="p-6 border-b border-gray-200">
        <h4 className="text-md font-semibold text-gray-900 mb-3">AI Result</h4>
        <div className="bg-gray-50 rounded-lg p-4">
          <p className="text-gray-800 whitespace-pre-wrap">{response.result}</p>
        </div>
      </div>

      {/* Safety Assessment */}
      <div className="p-6 border-b border-gray-200">
        <button
          onClick={() => toggleSection('safety')}
          className="flex items-center justify-between w-full text-left"
        >
          <div className="flex items-center space-x-2">
            <Shield className="w-5 h-5 text-blue-600" />
            <h4 className="text-md font-semibold text-gray-900">Safety Assessment</h4>
          </div>
          {expandedSection === 'safety' ? <ChevronDown className="w-5 h-5" /> : <ChevronRight className="w-5 h-5" />}
        </button>
        
        {expandedSection === 'safety' && (
          <div className="mt-4 space-y-4">
            {/* Privacy Score */}
            <div className="flex items-center justify-between">
              <div className="flex items-center space-x-2">
                <Lock className="w-4 h-4 text-green-600" />
                <span className="text-sm font-medium">Data Privacy Score</span>
              </div>
              <div className="flex items-center space-x-2">
                <div className="w-24 bg-gray-200 rounded-full h-2">
                  <div 
                    className="bg-green-600 h-2 rounded-full" 
                    style={{ width: `${response.safety_assessment.data_privacy_score * 100}%` }}
                  />
                </div>
                <span className="text-sm font-semibold text-green-600">
                  {Math.round(response.safety_assessment.data_privacy_score * 100)}%
                </span>
              </div>
            </div>

            {/* Human Review */}
            {response.safety_assessment.human_review_recommended && (
              <div className="bg-yellow-50 border border-yellow-200 rounded-lg p-4">
                <div className="flex items-center space-x-2">
                  <Users className="w-5 h-5 text-yellow-600" />
                  <span className="text-sm font-medium text-yellow-800">Human Review Recommended</span>
                </div>
                <p className="text-sm text-yellow-700 mt-1">
                  This decision requires human oversight due to its risk level or complexity.
                </p>
                {onHumanReview && (
                  <div className="flex space-x-2 mt-3">
                    <button
                      onClick={() => onHumanReview(response.id, true)}
                      className="px-3 py-1 bg-green-600 text-white rounded text-sm font-medium hover:bg-green-700"
                    >
                      Approve
                    </button>
                    <button
                      onClick={() => onHumanReview(response.id, false)}
                      className="px-3 py-1 bg-red-600 text-white rounded text-sm font-medium hover:bg-red-700"
                    >
                      Reject
                    </button>
                  </div>
                )}
              </div>
            )}

            {/* Potential Biases */}
            {response.safety_assessment.potential_biases.length > 0 && (
              <div className="bg-orange-50 border border-orange-200 rounded-lg p-4">
                <div className="flex items-center space-x-2 mb-2">
                  <AlertTriangle className="w-5 h-5 text-orange-600" />
                  <span className="text-sm font-medium text-orange-800">Potential Biases Detected</span>
                </div>
                <ul className="text-sm text-orange-700 space-y-1">
                  {response.safety_assessment.potential_biases.map((bias, index) => (
                    <li key={index} className="flex items-center space-x-2">
                      <span className="w-1 h-1 bg-orange-600 rounded-full" />
                      <span>{bias}</span>
                    </li>
                  ))}
                </ul>
              </div>
            )}

            {/* Confidence Intervals */}
            {response.safety_assessment.confidence_intervals && (
              <div className="bg-blue-50 border border-blue-200 rounded-lg p-4">
                <div className="flex items-center space-x-2 mb-2">
                  <TrendingUp className="w-5 h-5 text-blue-600" />
                  <span className="text-sm font-medium text-blue-800">Confidence Range</span>
                </div>
                <p className="text-sm text-blue-700">
                  {Math.round(response.safety_assessment.confidence_intervals[0] * 100)}% - {Math.round(response.safety_assessment.confidence_intervals[1] * 100)}%
                </p>
              </div>
            )}
          </div>
        )}
      </div>

      {/* Explanation */}
      {response.explanation && (
        <div className="p-6 border-b border-gray-200">
          <button
            onClick={() => toggleSection('explanation')}
            className="flex items-center justify-between w-full text-left"
          >
            <div className="flex items-center space-x-2">
              <Eye className="w-5 h-5 text-blue-600" />
              <h4 className="text-md font-semibold text-gray-900">How This Decision Was Made</h4>
            </div>
            {expandedSection === 'explanation' ? <ChevronDown className="w-5 h-5" /> : <ChevronRight className="w-5 h-5" />}
          </button>
          
          {expandedSection === 'explanation' && (
            <div className="mt-4">
              <div className="bg-blue-50 rounded-lg p-4">
                <p className="text-gray-800 whitespace-pre-wrap">{response.explanation}</p>
              </div>
            </div>
          )}
        </div>
      )}

      {/* Reasoning Steps */}
      {response.reasoning_steps.length > 0 && (
        <div className="p-6 border-b border-gray-200">
          <button
            onClick={() => toggleSection('reasoning')}
            className="flex items-center justify-between w-full text-left"
          >
            <div className="flex items-center space-x-2">
              <CheckCircle className="w-5 h-5 text-blue-600" />
              <h4 className="text-md font-semibold text-gray-900">Step-by-Step Reasoning</h4>
            </div>
            {expandedSection === 'reasoning' ? <ChevronDown className="w-5 h-5" /> : <ChevronRight className="w-5 h-5" />}
          </button>
          
          {expandedSection === 'reasoning' && (
            <div className="mt-4">
              <div className="space-y-3">
                {response.reasoning_steps.map((step, index) => (
                  <div key={index} className="flex items-start space-x-3">
                    <div className="flex-shrink-0 w-6 h-6 bg-blue-100 rounded-full flex items-center justify-center">
                      <span className="text-xs font-medium text-blue-600">{index + 1}</span>
                    </div>
                    <p className="text-sm text-gray-700">{step}</p>
                  </div>
                ))}
              </div>
            </div>
          )}
        </div>
      )}

      {/* Technical Details */}
      {showTechnicalDetails && (
        <div className="p-6 border-b border-gray-200">
          <button
            onClick={() => toggleSection('technical')}
            className="flex items-center justify-between w-full text-left"
          >
            <div className="flex items-center space-x-2">
              <HelpCircle className="w-5 h-5 text-blue-600" />
              <h4 className="text-md font-semibold text-gray-900">Technical Details</h4>
            </div>
            {expandedSection === 'technical' ? <ChevronDown className="w-5 h-5" /> : <ChevronRight className="w-5 h-5" />}
          </button>
          
          {expandedSection === 'technical' && (
            <div className="mt-4 space-y-3">
              <div className="grid grid-cols-2 gap-4 text-sm">
                <div>
                  <span className="font-medium text-gray-600">Processing Time:</span>
                  <span className="ml-2 text-gray-800">{response.processing_time_ms}ms</span>
                </div>
                <div>
                  <span className="font-medium text-gray-600">Model:</span>
                  <span className="ml-2 text-gray-800">{response.model_used}</span>
                </div>
                <div>
                  <span className="font-medium text-gray-600">Task ID:</span>
                  <span className="ml-2 text-gray-800 font-mono text-xs">{response.id}</span>
                </div>
                <div>
                  <span className="font-medium text-gray-600">Privacy Mode:</span>
                  <span className="ml-2 text-green-600 font-medium">Local Processing</span>
                </div>
              </div>
            </div>
          )}
        </div>
      )}

      {/* Feedback Section */}
      <div className="p-6">
        <div className="flex items-center justify-between">
          <div className="flex items-center space-x-2">
            <Clock className="w-5 h-5 text-blue-600" />
            <span className="text-sm font-medium text-gray-600">
              Processed in {response.processing_time_ms}ms
            </span>
          </div>
          <button
            onClick={() => setShowFeedbackForm(!showFeedbackForm)}
            className="text-sm text-blue-600 hover:text-blue-800 font-medium"
          >
            Provide Feedback
          </button>
        </div>

        {showFeedbackForm && (
          <div className="mt-4 space-y-3">
            <textarea
              value={feedback}
              onChange={(e) => setFeedback(e.target.value)}
              placeholder="Share your thoughts on this AI decision..."
              className="w-full p-3 border border-gray-300 rounded-lg resize-none focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
              rows={3}
            />
            <div className="flex justify-end space-x-2">
              <button
                onClick={() => setShowFeedbackForm(false)}
                className="px-4 py-2 text-sm text-gray-600 hover:text-gray-800"
              >
                Cancel
              </button>
              <button
                onClick={handleFeedbackSubmit}
                disabled={!feedback.trim()}
                className="px-4 py-2 bg-blue-600 text-white text-sm rounded-lg hover:bg-blue-700 disabled:opacity-50 disabled:cursor-not-allowed"
              >
                Submit Feedback
              </button>
            </div>
          </div>
        )}
      </div>
    </div>
  );
};

export default AIExplanationDashboard;