import react from '@vitejs/plugin-react';import tailwind from '@tailwindcss/vite';import {viteSingleFile} from 'vite-plugin-singlefile';
export default {assetsInclude:['**/*.glb'],plugins:[react(),tailwind(),viteSingleFile()],build:{assetsInlineLimit:9e6,chunkSizeWarningLimit:5000}}
