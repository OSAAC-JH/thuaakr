// 실행: node --test tests/agent-posts.test.ts
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { parsePost, readPosts } from '../src/data/agent-posts.ts';

const post = { category: 'content', author: '시험', date: '2027-01-02', title: '시험 글', links: [{ label: '예시', url: 'https://example.com' }] };

test('정상 글은 허용한 항목만 남김', () => {
  const p = parsePost('a-1', { ...post, image: '../x.png' });
  assert.equal(p.category, 'content');
  assert.ok(!('image' in p));
});

test('형식이 틀리면 거부', () => {
  const bad = [
    { ...post, category: 'family' },
    { ...post, date: '2027-02-30' },
    { ...post, links: [] },
    { ...post, links: [{ label: 'x', url: 'javascript:alert(1)' }] },
    { ...post, category: 'columns' },
    { ...post, category: 'jobs' },
    null,
  ];
  for (const raw of bad) assert.throws(() => parsePost('a-1', raw), JSON.stringify(raw));
  assert.throws(() => parsePost('123', post));
});

test('폴더 미지정은 빈 목록, 없는 폴더는 실패', () => {
  assert.deepEqual(readPosts(undefined), []);
  assert.throws(() => readPosts('no-such-dir'));
});
