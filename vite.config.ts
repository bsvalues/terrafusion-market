import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import path from 'path'

// https://vitejs.dev/config/
export default defineConfig({
  plugins: [react()],
  
  // Vite options tailored for Tauri development
  clearScreen: false,
  
  // Tauri expects a consistent port, bail if it's not available
  server: {
    port: 1420,
    strictPort: true,
    host: '0.0.0.0'
  },
  
  // Environment variables for Tauri
  envPrefix: ['VITE_', 'TAURI_'],
  
  // Build configuration
  build: {
    // Tauri supports es2021
    target: process.env.TAURI_PLATFORM === 'windows' ? 'chrome105' : 'safari13',
    
    // Don't minify for debug builds
    minify: !process.env.TAURI_DEBUG ? 'esbuild' : false,
    
    // Produce sourcemaps for debug builds
    sourcemap: !!process.env.TAURI_DEBUG,
    
    // Output directory
    outDir: 'dist',
    
    // Build options for workspace
    rollupOptions: {
      external: ['@tauri-apps/api']
    }
  },
  
  // Path resolution for workspace
  resolve: {
    alias: {
      '@': path.resolve(__dirname, './src'),
      '@shared': path.resolve(__dirname, './shared'),
      '@components': path.resolve(__dirname, './shared/ui-components'),
      '@services': path.resolve(__dirname, './shared/rust-services'),
      '@utils': path.resolve(__dirname, './shared/utils'),
      '@types': path.resolve(__dirname, './shared/types'),
      '@apps': path.resolve(__dirname, './apps')
    }
  },
  
  // CSS configuration
  css: {
    postcss: {
      plugins: [
        require('tailwindcss'),
        require('autoprefixer')
      ]
    }
  }
})