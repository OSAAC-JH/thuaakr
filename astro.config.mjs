import { defineConfig } from 'astro/config';

// 주소가 정해지면 SITE_URL로 바꾸고, 하위 경로에 배포할 때만 BASE_PATH를 씁니다.
export default defineConfig({
  site: process.env.SITE_URL || undefined,
  base: process.env.BASE_PATH || '/',
});
