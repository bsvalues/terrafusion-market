import React from 'react';
import { motion } from 'framer-motion';
import { clsx } from 'clsx';
import { Loader2 } from 'lucide-react';

export interface ButtonProps extends React.ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: 'primary' | 'secondary' | 'outline' | 'ghost' | 'terra-gradient' | 'championship';
  size?: 'sm' | 'md' | 'lg' | 'xl';
  loading?: boolean;
  magical?: boolean;
  leftIcon?: React.ReactNode;
  rightIcon?: React.ReactNode;
  fullWidth?: boolean;
  glowOnHover?: boolean;
}

const Button = React.forwardRef<HTMLButtonElement, ButtonProps>(
  ({ 
    className, 
    variant = 'primary', 
    size = 'md', 
    loading = false,
    magical = false,
    leftIcon,
    rightIcon,
    fullWidth = false,
    glowOnHover = false,
    children, 
    disabled,
    ...props 
  }, ref) => {
    const baseClasses = 'relative inline-flex items-center justify-center rounded-xl font-semibold transition-all duration-300 focus:outline-none focus:ring-2 focus:ring-offset-2 disabled:opacity-50 disabled:cursor-not-allowed overflow-hidden';

    const variantClasses = {
      primary: 'bg-blue-600 text-white hover:bg-blue-700 focus:ring-blue-500 shadow-lg hover:shadow-xl',
      secondary: 'bg-gray-100 text-gray-900 hover:bg-gray-200 focus:ring-gray-500',
      outline: 'border-2 border-gray-300 text-gray-700 hover:bg-gray-50 focus:ring-gray-500',
      ghost: 'text-gray-600 hover:bg-gray-100 focus:ring-gray-500',
      'terra-gradient': 'bg-gradient-to-r from-blue-600 to-indigo-600 text-white hover:from-blue-700 hover:to-indigo-700 focus:ring-blue-500 shadow-lg hover:shadow-2xl',
      championship: 'bg-gradient-to-r from-purple-600 via-blue-600 to-indigo-600 text-white hover:from-purple-700 hover:via-blue-700 hover:to-indigo-700 focus:ring-purple-500 shadow-xl hover:shadow-2xl'
    };

    const sizeClasses = {
      sm: 'px-3 py-2 text-sm',
      md: 'px-4 py-2.5 text-sm',
      lg: 'px-6 py-3 text-base',
      xl: 'px-8 py-4 text-lg'
    };

    const magicalVariants = {
      initial: { scale: 1 },
      hover: { 
        scale: 1.05,
        y: -2,
        transition: {
          duration: 0.2,
          ease: [0.4, 0, 0.2, 1]
        }
      },
      tap: { 
        scale: 0.95,
        transition: {
          duration: 0.1,
          ease: [0.4, 0, 0.2, 1]
        }
      }
    };

    const shimmerVariants = {
      initial: { x: '-100%' },
      hover: { 
        x: '100%',
        transition: {
          duration: 0.6,
          ease: 'easeInOut'
        }
      }
    };

    return (
      <motion.button
        ref={ref}
        className={clsx(
          baseClasses,
          variantClasses[variant],
          sizeClasses[size],
          fullWidth && 'w-full',
          glowOnHover && 'hover:shadow-2xl hover:shadow-blue-500/25',
          magical && 'transform-gpu',
          className
        )}
        variants={magical ? magicalVariants : undefined}
        initial={magical ? "initial" : undefined}
        whileHover={magical ? "hover" : undefined}
        whileTap={magical ? "tap" : undefined}
        disabled={disabled || loading}
        style={{
          transformStyle: 'preserve-3d',
          backfaceVisibility: 'hidden'
        }}
        {...(props as any)}
      >
        {/* Shimmer effect overlay */}
        {magical && !loading && (
          <motion.div
            className="absolute inset-0 bg-gradient-to-r from-transparent via-white/20 to-transparent -skew-x-12"
            variants={shimmerVariants}
            initial="initial"
            whileHover="hover"
          />
        )}

        {/* Championship sparkle effect */}
        {variant === 'championship' && (
          <div className="absolute top-1 right-1 text-yellow-400 text-xs animate-pulse">
            ✨
          </div>
        )}

        <div className="relative flex items-center justify-center space-x-2">
          {loading ? (
            <>
              <Loader2 className="w-4 h-4 animate-spin" />
              <span>Loading...</span>
            </>
          ) : (
            <>
              {leftIcon && <span className="flex-shrink-0">{leftIcon}</span>}
              {children && <span>{children}</span>}
              {rightIcon && <span className="flex-shrink-0">{rightIcon}</span>}
            </>
          )}
        </div>

        {/* Enhanced focus ring for accessibility */}
        <div className="absolute inset-0 rounded-xl opacity-0 focus-within:opacity-100 transition-opacity duration-200 ring-2 ring-blue-500 ring-offset-2 pointer-events-none" />
      </motion.button>
    );
  }
);

Button.displayName = 'TerraButton';

export { Button };