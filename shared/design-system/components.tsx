/**
 * TerraFusion Unified Component Library
 * Championship-level reusable components
 * "Simplicity is the ultimate sophistication" - Leonardo da Vinci
 */

import React, { ButtonHTMLAttributes, InputHTMLAttributes, ReactNode } from 'react';
import { colors, spacing, radius, shadows, typography, transitions } from './index';

// Button Component
interface ButtonProps extends ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: 'primary' | 'secondary' | 'outline' | 'ghost';
  size?: 'sm' | 'md' | 'lg';
  isLoading?: boolean;
  leftIcon?: ReactNode;
  rightIcon?: ReactNode;
}

export const Button: React.FC<ButtonProps> = ({
  variant = 'primary',
  size = 'md',
  isLoading = false,
  leftIcon,
  rightIcon,
  children,
  disabled,
  className = '',
  ...props
}) => {
  const sizeClasses = {
    sm: `px-3 py-1.5 text-sm`,
    md: `px-4 py-2 text-base`,
    lg: `px-6 py-3 text-lg`,
  };

  const variantClasses = {
    primary: `bg-primary-500 text-white hover:bg-primary-600 active:bg-primary-700`,
    secondary: `bg-secondary-500 text-white hover:bg-secondary-600 active:bg-secondary-700`,
    outline: `bg-transparent text-primary-500 border border-primary-500 hover:bg-primary-50`,
    ghost: `bg-transparent text-neutral-700 hover:bg-neutral-100`,
  };

  const baseClasses = `
    inline-flex items-center justify-center
    font-medium rounded-md
    transition-all duration-200
    focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-primary-500
    disabled:opacity-50 disabled:cursor-not-allowed
  `;

  return (
    <button
      className={`
        ${baseClasses}
        ${sizeClasses[size]}
        ${variantClasses[variant]}
        ${className}
      `}
      disabled={disabled || isLoading}
      {...props}
    >
      {isLoading ? (
        <LoadingSpinner className="mr-2" />
      ) : leftIcon ? (
        <span className="mr-2">{leftIcon}</span>
      ) : null}
      {children}
      {rightIcon && <span className="ml-2">{rightIcon}</span>}
    </button>
  );
};

// Input Component
interface InputProps extends InputHTMLAttributes<HTMLInputElement> {
  label?: string;
  error?: string;
  helperText?: string;
}

export const Input: React.FC<InputProps> = ({
  label,
  error,
  helperText,
  className = '',
  ...props
}) => {
  return (
    <div className="w-full">
      {label && (
        <label className="block text-sm font-medium text-neutral-700 mb-1">
          {label}
        </label>
      )}
      <input
        className={`
          w-full px-3 py-2
          border rounded-md
          text-base
          transition-all duration-200
          focus:outline-none focus:ring-2 focus:ring-offset-2
          ${error 
            ? 'border-error focus:ring-error' 
            : 'border-neutral-300 focus:ring-primary-500 focus:border-primary-500'
          }
          ${className}
        `}
        {...props}
      />
      {(error || helperText) && (
        <p className={`mt-1 text-sm ${error ? 'text-error' : 'text-neutral-600'}`}>
          {error || helperText}
        </p>
      )}
    </div>
  );
};

// Card Component
interface CardProps {
  children: ReactNode;
  className?: string;
  variant?: 'elevated' | 'outlined' | 'filled';
  padding?: keyof typeof spacing;
}

export const Card: React.FC<CardProps> = ({
  children,
  className = '',
  variant = 'elevated',
  padding = '4',
}) => {
  const variantClasses = {
    elevated: `bg-white shadow-md`,
    outlined: `bg-white border border-neutral-200`,
    filled: `bg-neutral-50`,
  };

  return (
    <div
      className={`
        rounded-lg
        ${variantClasses[variant]}
        p-${padding}
        ${className}
      `}
    >
      {children}
    </div>
  );
};

// LoadingSpinner Component
interface LoadingSpinnerProps {
  size?: 'sm' | 'md' | 'lg';
  className?: string;
}

export const LoadingSpinner: React.FC<LoadingSpinnerProps> = ({
  size = 'md',
  className = '',
}) => {
  const sizeClasses = {
    sm: 'w-4 h-4',
    md: 'w-6 h-6',
    lg: 'w-8 h-8',
  };

  return (
    <svg
      className={`animate-spin ${sizeClasses[size]} ${className}`}
      xmlns="http://www.w3.org/2000/svg"
      fill="none"
      viewBox="0 0 24 24"
    >
      <circle
        className="opacity-25"
        cx="12"
        cy="12"
        r="10"
        stroke="currentColor"
        strokeWidth="4"
      />
      <path
        className="opacity-75"
        fill="currentColor"
        d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"
      />
    </svg>
  );
};

// Badge Component
interface BadgeProps {
  children: ReactNode;
  variant?: 'default' | 'primary' | 'secondary' | 'success' | 'warning' | 'error';
  size?: 'sm' | 'md';
}

export const Badge: React.FC<BadgeProps> = ({
  children,
  variant = 'default',
  size = 'md',
}) => {
  const variantClasses = {
    default: 'bg-neutral-100 text-neutral-700',
    primary: 'bg-primary-100 text-primary-700',
    secondary: 'bg-secondary-100 text-secondary-700',
    success: 'bg-green-100 text-green-700',
    warning: 'bg-orange-100 text-orange-700',
    error: 'bg-red-100 text-red-700',
  };

  const sizeClasses = {
    sm: 'px-2 py-0.5 text-xs',
    md: 'px-2.5 py-1 text-sm',
  };

  return (
    <span
      className={`
        inline-flex items-center
        font-medium rounded-full
        ${variantClasses[variant]}
        ${sizeClasses[size]}
      `}
    >
      {children}
    </span>
  );
};

// Alert Component
interface AlertProps {
  children: ReactNode;
  variant?: 'info' | 'success' | 'warning' | 'error';
  title?: string;
  onClose?: () => void;
}

export const Alert: React.FC<AlertProps> = ({
  children,
  variant = 'info',
  title,
  onClose,
}) => {
  const variantClasses = {
    info: 'bg-blue-50 text-blue-800 border-blue-200',
    success: 'bg-green-50 text-green-800 border-green-200',
    warning: 'bg-orange-50 text-orange-800 border-orange-200',
    error: 'bg-red-50 text-red-800 border-red-200',
  };

  const iconClasses = {
    info: '💡',
    success: '✅',
    warning: '⚠️',
    error: '❌',
  };

  return (
    <div
      className={`
        p-4 rounded-lg border
        ${variantClasses[variant]}
      `}
      role="alert"
    >
      <div className="flex">
        <div className="flex-shrink-0 mr-3 text-xl">
          {iconClasses[variant]}
        </div>
        <div className="flex-grow">
          {title && (
            <h3 className="font-medium mb-1">{title}</h3>
          )}
          <div className="text-sm">{children}</div>
        </div>
        {onClose && (
          <button
            onClick={onClose}
            className="ml-4 flex-shrink-0 text-neutral-400 hover:text-neutral-600"
          >
            ✕
          </button>
        )}
      </div>
    </div>
  );
};

// Progress Component
interface ProgressProps {
  value: number;
  max?: number;
  variant?: 'primary' | 'secondary' | 'success' | 'warning' | 'error';
  size?: 'sm' | 'md' | 'lg';
  showLabel?: boolean;
}

export const Progress: React.FC<ProgressProps> = ({
  value,
  max = 100,
  variant = 'primary',
  size = 'md',
  showLabel = false,
}) => {
  const percentage = Math.min(Math.max((value / max) * 100, 0), 100);

  const variantClasses = {
    primary: 'bg-primary-500',
    secondary: 'bg-secondary-500',
    success: 'bg-green-500',
    warning: 'bg-orange-500',
    error: 'bg-red-500',
  };

  const sizeClasses = {
    sm: 'h-1',
    md: 'h-2',
    lg: 'h-3',
  };

  return (
    <div className="w-full">
      <div className={`w-full bg-neutral-200 rounded-full ${sizeClasses[size]}`}>
        <div
          className={`
            ${variantClasses[variant]}
            ${sizeClasses[size]}
            rounded-full transition-all duration-300
          `}
          style={{ width: `${percentage}%` }}
        />
      </div>
      {showLabel && (
        <p className="mt-1 text-sm text-neutral-600">{percentage.toFixed(0)}%</p>
      )}
    </div>
  );
};

// Export all components
export const TerraFusionComponents = {
  Button,
  Input,
  Card,
  LoadingSpinner,
  Badge,
  Alert,
  Progress,
} as const;

export default TerraFusionComponents;