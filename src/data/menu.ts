/** 전체 메뉴. 상단 메뉴와 홈의 사이트맵이 함께 사용합니다. 하위 메뉴는 각 페이지의 목차와 분류를 그대로 가져옵니다. */
import { sections as aboutSections } from './about';
import { categories } from './alumni';
import { sections as feedSections, shortcuts } from './feed';
import { guides } from './guide';

const home = import.meta.env.BASE_URL.replace(/\/?$/, '/');

export interface MenuLink { label: string; href: string }
/** 하위 항목이 있는 묶음. 자체 페이지가 없으면 href를 적지 않습니다. external은 학교 사이트로 연결되는 묶음입니다. */
export interface MenuGroup { label: string; href?: string; external?: boolean; links: MenuLink[] }
export interface Menu extends MenuLink { links?: MenuLink[]; groups?: MenuGroup[] }

const anchors = (page: string, sections: string[][]) => sections.map(([id, label]) => ({ label, href: `${page}#${id}` }));

export const menu: Menu[] = [
  { label: '교우회 소개', href: `${home}about/`, links: anchors(`${home}about/`, aboutSections) },
  {
    label: '교우회 소식',
    href: `${home}news/`,
    links: [{ label: '공지사항', href: `${home}news/#notices` }],
    groups: [{
      label: '동문 소식',
      href: `${home}news/alumni/`,
      links: [
        ...categories.map((c) => ({ label: c.name, href: `${home}news/alumni/${c.id}/` })),
        { label: '소식 보내기', href: `${home}news/alumni/#submit` },
      ],
    }],
  },
  {
    label: '행사',
    href: `${home}events/`,
    links: [
      { label: '예정 행사', href: `${home}events/#upcoming` },
      { label: '칭화포럼', href: `${home}events/forum/` },
      { label: '지난 행사', href: `${home}events/#past` },
    ],
  },
  {
    label: '모교소식',
    href: `${home}tsinghua/`,
    links: feedSections.map((s) => ({ label: s.title, href: `${home}tsinghua/${s.slug}/` })),
    groups: [{ label: '학교 바로가기', external: true, links: shortcuts.map(([label, href]) => ({ label, href })) }],
  },
  {
    label: '칭화대 가이드',
    href: `${home}guide/`,
    groups: guides.map((g) => ({ label: g.title, href: `${home}guide/${g.path}`, links: anchors(`${home}guide/${g.path}`, g.sections) })),
  },
  {
    label: '참여',
    href: `${home}join/`,
    links: [
      { label: '가입 안내', href: `${home}join/#membership` },
      { label: '문의', href: `${home}join/#inquiry` },
    ],
  },
];
