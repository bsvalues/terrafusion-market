import React from 'react';
import { motion } from 'framer-motion';
import { clsx } from 'clsx';
import { AlertCircle, Check, Loader2 } from 'lucide-react';

export interface InputProps extends React.InputHTMLAttributes<HTMLInputElement> {
  label?: string;
  error?: string;
  success?: string;
  helperText?: string;
  variant?: 'default' | 'filled' | 'outlined' | 'glass' | 'terra-gradient';
  inputSize?: 'sm' | 'md' | 'lg' | 'xl';
  fullWidth?: boolean;
  leftIcon?: React.ReactNode;
  rightIcon?: React.ReactNode;
  magical?: boolean;
  loading?: boolean;
  glowOnFocus?: boolean;
}

const Input = React.forwardRef<HTMLInputElement, InputProps>(
  ({
    className,
    label,
    error,
    success,
    helperText,
    variant = 'default',
    inputSize = 'md',
    fullWidth = false,
    leftIcon,
    rightIcon,
    magical = false,
    loading = false,
    glowOnFocus = false,
    disabled,
    ...props
  }, ref) => {
    const hasError = !!error;
    const hasSuccess = !!success;

    const inputVariants = {
      default: 'border border-gray-300 bg-white focus:border-blue-500 focus:ring-blue-500/20',
      filled: 'border-0 bg-gray-100 focus:bg-white focus:ring-2 focus:ring-blue-500/20',
      outlined: 'border-2 border-gray-300 bg-transparent focus:border-blue-500 focus:ring-blue-500/20',
      glass: 'bg-white/10 backdrop-blur-xl border border-white/20 focus:border-blue-400/50 focus:ring-blue-400/20',
      'terra-gradient': 'bg-gradient-to-r from-blue-50 to-indigo-50 border border-blue-200 focus:border-blue-500 focus:ring-blue-500/20'
    };

    const sizeVariants = {
      sm: 'px-3 py-2 text-sm',
      md: 'px-4 py-2.5 text-base',
      lg: 'px-4 py-3 text-lg',
      xl: 'px-6 py-4 text-xl'
    };

    const iconSizeVariants = {
      sm: 16,
      md: 20,
      lg: 24,
      xl: 28
    };

    return (
      <div className={clsx('flex flex-col', fullWidth && 'w-full')}>
        {label && (
          <label className="mb-2 text-sm font-medium text-gray-700">
            {label}
          </label>
        )}
        
        <div className="relative">
          {leftIcon && (
            <div className="absolute left-3 top-1/2 transform -translate-y-1/2 text-gray-400">
              {React.cloneElement(leftIcon as React.ReactElement, {
                size: iconSizeVariants[inputSize]
              })}
            </div>
          )}

          <motion.input
            ref={ref}
            className={clsx(
              'rounded-xl transition-all duration-300 focus:outline-none focus:ring-2 placeholder-gray-400 focus:placeholder-gray-300',
              inputVariants[variant],
              sizeVariants[inputSize],
              leftIcon && (inputSize === 'xl' ? 'pl-14' : inputSize === 'lg' ? 'pl-12' : 'pl-10'),
              (rightIcon || hasError || hasSuccess || loading) && (inputSize === 'xl' ? 'pr-14' : inputSize === 'lg' ? 'pr-12' : 'pr-10'),
              hasError && 'border-red-300 focus:border-red-500 focus:ring-red-500/20',
              hasSuccess && 'border-green-300 focus:border-green-500 focus:ring-green-500/20',
              disabled && 'opacity-50 cursor-not-allowed bg-gray-50',
              fullWidth && 'w-full',
              magical && 'transform-gpu',
              glowOnFocus && 'focus:shadow-2xl focus:shadow-blue-500/25',
              className
            )}
            disabled={disabled || loading}
            whileFocus={magical ? { scale: 1.02, y: -2 } : undefined}
            transition={magical ? { duration: 0.2, ease: [0.4, 0, 0.2, 1] } : undefined}
            style={{
              transformStyle: 'preserve-3d',
              backfaceVisibility: 'hidden'
            }}
            {...(props as any)}
          />

          {/* Magical shimmer effect */}
          {magical && !hasError && (
            <div className="absolute inset-0 rounded-xl opacity-0 focus-within:opacity-100 transition-opacity duration-300 pointer-events-none overflow-hidden">
              <div className="absolute inset-0 bg-gradient-to-r from-transparent via-blue-400/10 to-transparent -skew-x-12 -translate-x-full focus-within:translate-x-full transition-transform duration-1000" />
            </div>
          )}

          {(rightIcon || hasError || hasSuccess || loading) && (
            <div className={clsx(
              'absolute top-1/2 transform -translate-y-1/2',
              inputSize === 'xl' ? 'right-6' : inputSize === 'lg' ? 'right-4' : 'right-3'
            )}>
              {loading && (
                <Loader2 
                  size={iconSizeVariants[inputSize]} 
                  className="text-blue-500 animate-spin" 
                />
              )}
              {hasError && !loading && (
                <motion.div
                  initial={{ scale: 0, rotate: -180 }}
                  animate={{ scale: 1, rotate: 0 }}
                  transition={{ duration: 0.3, ease: [0.4, 0, 0.2, 1] }}
                >
                  <AlertCircle 
                    size={iconSizeVariants[inputSize]} 
                    className="text-red-500" 
                  />
                </motion.div>
              )}
              {hasSuccess && !hasError && !loading && (
                <motion.div
                  initial={{ scale: 0, rotate: -180 }}
                  animate={{ scale: 1, rotate: 0 }}
                  transition={{ duration: 0.3, ease: [0.4, 0, 0.2, 1] }}
                >
                  <Check 
                    size={iconSizeVariants[inputSize]} 
                    className="text-green-500" 
                  />
                </motion.div>
              )}
              {!hasError && !hasSuccess && !loading && rightIcon && (
                <div className="text-gray-400">
                  {React.cloneElement(rightIcon as React.ReactElement, {
                    size: iconSizeVariants[inputSize]
                  })}
                </div>
              )}
            </div>
          )}
        </div>

        {(error || success || helperText) && (
          <motion.div
            initial={{ opacity: 0, y: -10 }}
            animate={{ opacity: 1, y: 0 }}
            className="mt-1 text-sm"
          >
            {error && (
              <span className="text-red-600 flex items-center gap-1">
                <AlertCircle size={14} />
                {error}
              </span>
            )}
            {success && !error && (
              <span className="text-green-600 flex items-center gap-1">
                <Check size={14} />
                {success}
              </span>
            )}
            {helperText && !error && !success && (
              <span className="text-gray-500">{helperText}</span>
            )}
          </motion.div>
        )}
      </div>
    );
  }
);

Input.displayName = 'Input';

export { Input };