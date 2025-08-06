import React from 'react';
import { motion } from 'framer-motion';
import { clsx } from 'clsx';

export interface CardProps extends React.HTMLAttributes<HTMLDivElement> {
  variant?: 'default' | 'elevated' | 'outlined' | 'glass' | 'terra-gradient';
  padding?: 'none' | 'sm' | 'md' | 'lg' | 'xl';
  interactive?: boolean;
  loading?: boolean;
  magical?: boolean;
  glowOnHover?: boolean;
  championship?: boolean;
}

const Card = React.forwardRef<HTMLDivElement, CardProps>(
  ({ 
    className, 
    variant = 'default', 
    padding = 'md', 
    interactive = false,
    loading = false,
    magical = false,
    glowOnHover = false,
    championship = false,
    children,
    ...props 
  }, ref) => {
    const cardVariants = {
      default: 'bg-white border border-gray-200 shadow-sm',
      elevated: 'bg-white shadow-lg border-0',
      outlined: 'bg-transparent border-2 border-gray-300',
      glass: 'bg-white/10 backdrop-blur-xl border border-white/20 shadow-xl',
      'terra-gradient': 'bg-gradient-to-br from-blue-50 to-indigo-100 border border-blue-200 shadow-lg'
    };

    const paddingVariants = {
      none: '',
      sm: 'p-3',
      md: 'p-6',
      lg: 'p-8',
      xl: 'p-12'
    };

    const magicalVariants = {
      hidden: { 
        opacity: 0, 
        y: 20, 
        scale: 0.95,
        filter: 'blur(5px)'
      },
      visible: { 
        opacity: 1, 
        y: 0, 
        scale: 1,
        filter: 'blur(0px)',
        transition: {
          duration: 0.6,
          ease: [0.4, 0, 0.2, 1]
        }
      }
    };

    const hoverEffects = interactive ? {
      y: magical ? -8 : -4,
      scale: 1.02,
      transition: {
        duration: 0.3,
        ease: [0.4, 0, 0.2, 1]
      }
    } : undefined;

    return (
      <motion.div
        ref={ref}
        className={clsx(
          'rounded-2xl transition-all duration-300 relative overflow-hidden',
          cardVariants[variant],
          paddingVariants[padding],
          interactive && 'cursor-pointer',
          glowOnHover && 'hover:shadow-2xl hover:shadow-blue-500/25',
          magical && 'transform-gpu',
          championship && 'championship-sparkle',
          loading && 'loading-shimmer',
          className
        )}
        variants={magical ? magicalVariants : undefined}
        initial={magical ? "hidden" : undefined}
        animate={magical ? "visible" : undefined}
        whileHover={hoverEffects}
        whileTap={interactive ? { scale: 0.98 } : undefined}
        style={{
          transformStyle: 'preserve-3d',
          backfaceVisibility: 'hidden'
        }}
        {...(props as any)}
      >
        {/* Magical shimmer effect overlay */}
        {magical && (
          <div className="absolute inset-0 opacity-0 hover:opacity-100 transition-opacity duration-500">
            <div className="absolute inset-0 bg-gradient-to-r from-transparent via-white/20 to-transparent -skew-x-12 -translate-x-full hover:translate-x-full transition-transform duration-1000" />
          </div>
        )}
        
        {/* Glass morphism enhancement */}
        {variant === 'glass' && (
          <div className="absolute inset-0 bg-gradient-to-br from-white/10 to-transparent pointer-events-none" />
        )}
        
        {/* Championship sparkle effect */}
        {championship && (
          <div className="absolute top-2 right-2 text-yellow-400 animate-pulse">
            ✨
          </div>
        )}

        {loading ? (
          <div className="space-y-4">
            <div className="flex items-center space-x-3">
              <div className="w-12 h-12 bg-gradient-to-r from-gray-200 to-gray-300 rounded-full animate-pulse" />
              <div className="flex-1 space-y-2">
                <div className="h-4 bg-gradient-to-r from-gray-200 to-gray-300 rounded animate-pulse" />
                <div className="h-3 bg-gradient-to-r from-gray-200 to-gray-300 rounded animate-pulse w-2/3" />
              </div>
            </div>
            <div className="space-y-2">
              <div className="h-3 bg-gradient-to-r from-gray-200 to-gray-300 rounded animate-pulse" />
              <div className="h-3 bg-gradient-to-r from-gray-200 to-gray-300 rounded animate-pulse w-5/6" />
              <div className="h-3 bg-gradient-to-r from-gray-200 to-gray-300 rounded animate-pulse w-3/4" />
            </div>
          </div>
        ) : (
          children
        )}
      </motion.div>
    );
  }
);

Card.displayName = 'TerraCard';

export { Card };