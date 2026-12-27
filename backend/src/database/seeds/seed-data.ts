import type {
  NewAgencyRow,
  NewEmergencyTypeRow,
  NewUserRow,
} from '../schema/index.js';
import type { AgencyCode, UserRole } from '../schema/enums.js';

export const DEFAULT_SEED_PASSWORD =
  process.env.SEED_DEFAULT_PASSWORD ?? 'QuyNhon@123';

export const SEED_AGENCIES: readonly NewAgencyRow[] = [
  {
    code: 'ENV',
    name: 'Môi trường đô thị',
    hotline: '02563822111',
    isActive: true,
  },
  {
    code: 'TRAFFIC',
    name: 'Giao thông và hạ tầng đường bộ',
    hotline: '02563822112',
    isActive: true,
  },
  {
    code: 'LIGHTING',
    name: 'Chiếu sáng công cộng',
    hotline: '02563822113',
    isActive: true,
  },
  {
    code: 'WATER',
    name: 'Cấp thoát nước đô thị',
    hotline: '02563822114',
    isActive: true,
  },
  {
    code: 'GREENERY',
    name: 'Cây xanh công viên',
    hotline: '02563822115',
    isActive: true,
  },
  {
    code: 'URBAN_ORDER',
    name: 'Trật tự đô thị',
    hotline: '02563822116',
    isActive: true,
  },
  {
    code: 'RESCUE',
    name: 'Đội cứu hộ phường/xã',
    hotline: '112',
    isActive: true,
  },
];

export interface SeedCategoryDefinition {
  name: string;
  defaultAgencyCode: Exclude<AgencyCode, 'RESCUE'> | null;
}

export const SEED_CATEGORIES: readonly SeedCategoryDefinition[] = [
  { name: 'Vệ sinh môi trường', defaultAgencyCode: 'ENV' },
  { name: 'Hạ tầng giao thông', defaultAgencyCode: 'TRAFFIC' },
  { name: 'Chiếu sáng công cộng', defaultAgencyCode: 'LIGHTING' },
  { name: 'Cấp thoát nước', defaultAgencyCode: 'WATER' },
  { name: 'Cây xanh đô thị', defaultAgencyCode: 'GREENERY' },
  { name: 'Trật tự đô thị', defaultAgencyCode: 'URBAN_ORDER' },
  { name: 'Vấn đề khác', defaultAgencyCode: null },
];

export interface SeedUserDefinition {
  fullName: string;
  phone: string;
  email: string;
  role: UserRole;
  agencyCode: AgencyCode | null;
  managedWard: string | null;
  homeWard: string | null;
}

export const SEED_USERS: readonly SeedUserDefinition[] = [
  {
    fullName: 'Điều phối viên Quy Nhơn',
    phone: '0900000001',
    email: 'dispatcher@iquynhon.vn',
    role: 'dispatcher',
    agencyCode: null,
    managedWard: 'Quy Nhơn',
    homeWard: 'Quy Nhơn',
  },
  {
    fullName: 'Cán bộ Môi trường',
    phone: '0900000002',
    email: 'env.staff@iquynhon.vn',
    role: 'agency',
    agencyCode: 'ENV',
    managedWard: 'Quy Nhơn',
    homeWard: 'Quy Nhơn',
  },
  {
    fullName: 'Cán bộ Giao thông',
    phone: '0900000003',
    email: 'traffic.staff@iquynhon.vn',
    role: 'agency',
    agencyCode: 'TRAFFIC',
    managedWard: 'Quy Nhơn',
    homeWard: 'Quy Nhơn',
  },
  {
    fullName: 'Người dân mẫu',
    phone: '0900000010',
    email: 'citizen@iquynhon.vn',
    role: 'citizen',
    agencyCode: null,
    managedWard: null,
    homeWard: 'Quy Nhơn',
  },
];

export function buildSeedUserRecords(
  passwordHash: string,
  agencyIdByCode: Map<string, number>,
): NewUserRow[] {
  return SEED_USERS.map((user) => {
    let agencyId: number | null = null;
    if (user.agencyCode !== null) {
      const resolvedId = agencyIdByCode.get(user.agencyCode);
      if (resolvedId === undefined) {
        throw new Error(
          `Missing agency id for code "${user.agencyCode}" while seeding user "${user.email}".`,
        );
      }
      agencyId = resolvedId;
    }

    return {
      fullName: user.fullName,
      phone: user.phone,
      email: user.email,
      passwordHash,
      role: user.role,
      agencyId,
      managedWard: user.managedWard,
      homeWard: user.homeWard,
      isActive: true,
    };
  });
}

export interface SeedEmergencyTypeDefinition {
  code: string;
  name: string;
  categoryName: string;
  responseMinutes: number;
  safetyTip: string;
}

export const SEED_EMERGENCY_TYPES: readonly SeedEmergencyTypeDefinition[] = [
  {
    code: 'FALLEN_TREE',
    name: 'Cây ngã, cành lớn chắn đường',
    categoryName: 'Cây xanh đô thị',
    responseMinutes: 120,
    safetyTip:
      'Giữ khoảng cách an toàn, không đứng dưới tán cây hoặc đường dây gần cây ngã và bật cảnh báo khi di chuyển qua khu vực.',
  },
  {
    code: 'OPEN_MANHOLE',
    name: 'Mất nắp cống, hố ga hở',
    categoryName: 'Cấp thoát nước',
    responseMinutes: 120,
    safetyTip:
      'Tránh đi sát mép hố ga, đặc biệt khi trời mưa hoặc thiếu ánh sáng; cảnh báo người xung quanh nếu an toàn.',
  },
  {
    code: 'ROAD_SINKHOLE',
    name: 'Sụt lún, hố sâu, sạt lở trên đường',
    categoryName: 'Hạ tầng giao thông',
    responseMinutes: 120,
    safetyTip:
      'Không điều khiển phương tiện đi vào vùng sụt lún hoặc có vết nứt mặt đường; rời xa khu vực có nguy cơ tiếp tục sạt lở.',
  },
  {
    code: 'SEVERE_FLOOD_PIPE',
    name: 'Ngập sâu, vỡ ống nước lớn',
    categoryName: 'Cấp thoát nước',
    responseMinutes: 180,
    safetyTip:
      'Hạn chế đi vào đoạn ngập sâu hoặc nước chảy xiết, chú ý hố ga ẩn dưới mặt nước và ngắt điện khu vực thấp nếu cần.',
  },
  {
    code: 'LIGHTING_ELECTRIC_LEAK',
    name: 'Rò điện, đứt dây đèn chiếu sáng',
    categoryName: 'Chiếu sáng công cộng',
    responseMinutes: 60,
    safetyTip:
      'Tuyệt đối không chạm vào cột đèn, dây điện đứt hoặc vũng nước gần đó; giữ khoảng cách và gọi Điện lực 19001909 nếu nghi ngờ sự cố lưới điện.',
  },
];

export function buildSeedEmergencyTypeRecords(
  categoryIdByName: Map<string, number>,
): NewEmergencyTypeRow[] {
  return SEED_EMERGENCY_TYPES.map((item) => {
    const categoryId = categoryIdByName.get(item.categoryName);
    if (categoryId === undefined) {
      throw new Error(
        `Missing category id for name "${item.categoryName}" while seeding emergency type "${item.code}".`,
      );
    }

    return {
      code: item.code,
      name: item.name,
      categoryId,
      responseMinutes: item.responseMinutes,
      safetyTip: item.safetyTip,
      isActive: true,
    };
  });
}
