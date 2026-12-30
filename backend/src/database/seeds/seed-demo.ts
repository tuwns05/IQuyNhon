import dotenv from 'dotenv';
import { eq } from 'drizzle-orm';
import { drizzle } from 'drizzle-orm/node-postgres';
import pg from 'pg';
import * as schema from '../schema/index.js';

dotenv.config({ quiet: true });

const databaseUrl = process.env.DATABASE_URL?.trim();
if (!databaseUrl) {
  throw new Error('DATABASE_URL is required to run demo seed.');
}

const DEMO_REPORTS = [
  {
    title: 'Mặt đường sụt lún đoạn ngã tư Nguyễn Tất Thành',
    description: 'Hố sâu khoảng 20cm ngay làn xe máy hướng ra Quảng trường.',
    lat: 13.7792,
    lng: 109.2332,
    address: '124 Nguyễn Tất Thành, Phường Quy Nhơn',
    wardName: 'Quy Nhơn',
    status: 'IN_PROGRESS' as const,
    priority: 'HIGH' as const,
    progressPercent: 45,
    upvoteCount: 38,
    reportType: 'NORMAL' as const,
    urgentStatus: null,
    categoryName: 'Hạ tầng giao thông',
    agencyCode: 'TRAFFIC',
  },
  {
    title: 'Cây xanh gãy cành chắn lối đi bộ công viên biển',
    description: 'Cành phượng lớn gãy sau gió mạnh, chắn lối đi bộ Xuân Diệu.',
    lat: 13.7785,
    lng: 109.2341,
    address: 'Công viên Xuân Diệu, Phường Quy Nhơn',
    wardName: 'Quy Nhơn',
    status: 'IN_PROGRESS' as const,
    priority: 'HIGH' as const,
    progressPercent: 20,
    upvoteCount: 24,
    reportType: 'URGENT' as const,
    urgentStatus: 'CONFIRMED' as const,
    emergencyTypeCode: 'FALLEN_TREE',
    categoryName: 'Cây xanh đô thị',
    agencyCode: 'GREENERY',
  },
  {
    title: 'Đèn chiếu sáng khu vực chợ Đầm tắt hàng loạt',
    description: '5 trụ đèn dọc tuyến đường vào chợ Đầm không sáng.',
    lat: 13.7805,
    lng: 109.2325,
    address: 'Khu vực Chợ Đầm, Phường Quy Nhơn',
    wardName: 'Quy Nhơn',
    status: 'RESOLVED' as const,
    priority: 'MEDIUM' as const,
    progressPercent: 100,
    upvoteCount: 19,
    reportType: 'NORMAL' as const,
    urgentStatus: null,
    categoryName: 'Chiếu sáng công cộng',
    agencyCode: 'LIGHTING',
  },
  {
    title: 'Nước thải tràn miệng cống đường An Dương Vương',
    description: 'Miệng cống thoát nước trước khu dân cư bị tắc nghẽn.',
    lat: 13.7535,
    lng: 109.2142,
    address: '210 An Dương Vương, Phường Quy Nhơn Nam',
    wardName: 'Quy Nhơn Nam',
    status: 'PENDING_VERIFICATION' as const,
    priority: 'HIGH' as const,
    progressPercent: 100,
    upvoteCount: 31,
    reportType: 'NORMAL' as const,
    urgentStatus: null,
    categoryName: 'Cấp thoát nước',
    agencyCode: 'WATER',
  },
  {
    title: 'Lấn chiếm vỉa hè khu vực ngã ba Phú Tài',
    description: 'Xe tải đậu chiếm vỉa hè giờ cao điểm gây ùn tắc.',
    lat: 13.8034,
    lng: 109.1862,
    address: 'Ngã ba Phú Tài, Phường Quy Nhơn Bắc',
    wardName: 'Quy Nhơn Bắc',
    status: 'IN_PROGRESS' as const,
    priority: 'MEDIUM' as const,
    progressPercent: 30,
    upvoteCount: 12,
    reportType: 'NORMAL' as const,
    urgentStatus: null,
    categoryName: 'Trật tự đô thị',
    agencyCode: 'URBAN_ORDER',
  },
  {
    title: 'Cống thoát nước khu công nghiệp Long Mỹ bị ngập nhẹ',
    description: 'Mưa lớn làm nước thoát chậm dọc tuyến Bùi Thị Xuân.',
    lat: 13.7445,
    lng: 109.1528,
    address: 'Đường QL1D, Phường Quy Nhơn Tây',
    wardName: 'Quy Nhơn Tây',
    status: 'RESOLVED' as const,
    priority: 'LOW' as const,
    progressPercent: 100,
    upvoteCount: 9,
    reportType: 'NORMAL' as const,
    urgentStatus: null,
    categoryName: 'Cấp thoát nước',
    agencyCode: 'WATER',
  },
  {
    title: 'Cột đèn ven đường Eo Gió - Nhơn Lý bị nghiêng',
    description: 'Trụ đèn gần lối xuống Eo Gió bị gió biển làm nghiêng.',
    lat: 13.852,
    lng: 109.275,
    address: 'Tuyến đường Eo Gió, Phường Quy Nhơn Đông',
    wardName: 'Quy Nhơn Đông',
    status: 'IN_PROGRESS' as const,
    priority: 'HIGH' as const,
    progressPercent: 40,
    upvoteCount: 27,
    reportType: 'NORMAL' as const,
    urgentStatus: null,
    categoryName: 'Chiếu sáng công cộng',
    agencyCode: 'LIGHTING',
  },
  {
    title: '[CHỜ DUYỆT] Phản ánh mới chưa kiểm duyệt tại Trần Phú',
    description:
      'Bài PENDING để kiểm chứng ẩn với dân, chỉ điều phối viên thấy.',
    lat: 13.7768,
    lng: 109.2295,
    address: '88 Trần Phú, Phường Quy Nhơn',
    wardName: 'Quy Nhơn',
    status: 'PENDING' as const,
    priority: 'MEDIUM' as const,
    progressPercent: 0,
    upvoteCount: 0,
    reportType: 'NORMAL' as const,
    urgentStatus: null,
    categoryName: 'Vệ sinh môi trường',
    agencyCode: null,
  },
  {
    title: '[CHỜ DUYỆT] Sự cố đèn đường cầu cảng Nhơn Châu',
    description: 'Bài PENDING tại xã đảo Nhơn Châu.',
    lat: 13.6215,
    lng: 109.342,
    address: 'Khu vực cầu cảng, Xã Nhơn Châu',
    wardName: 'Nhơn Châu',
    status: 'PENDING' as const,
    priority: 'LOW' as const,
    progressPercent: 0,
    upvoteCount: 0,
    reportType: 'NORMAL' as const,
    urgentStatus: null,
    categoryName: 'Chiếu sáng công cộng',
    agencyCode: null,
  },
];

const pool = new pg.Pool({ connectionString: databaseUrl });

try {
  const db = drizzle(pool, { schema });
  const [citizen] = await db
    .select()
    .from(schema.users)
    .where(eq(schema.users.role, 'citizen'))
    .limit(1);
  if (!citizen)
    throw new Error('No citizen user found. Run `npm run db:seed` first.');

  const [dispatcher] = await db
    .select()
    .from(schema.users)
    .where(eq(schema.users.role, 'dispatcher'))
    .limit(1);
  const categoryByName = new Map(
    (await db.select().from(schema.categories)).map((c) => [c.name, c.id]),
  );
  const agencyByCode = new Map(
    (await db.select().from(schema.agencies)).map((a) => [a.code, a.id]),
  );
  const emergencyByCode = new Map(
    (await db.select().from(schema.emergencyTypes)).map((e) => [e.code, e.id]),
  );

  let inserted = 0;
  for (const item of DEMO_REPORTS) {
    const existing = await db
      .select({ id: schema.reports.id })
      .from(schema.reports)
      .where(eq(schema.reports.title, item.title))
      .limit(1);
    const categoryId = categoryByName.get(item.categoryName);
    if (existing.length > 0 || !categoryId) continue;

    await db.insert(schema.reports).values({
      title: item.title,
      description: item.description,
      lat: item.lat,
      lng: item.lng,
      address: item.address,
      wardName: item.wardName,
      beforeImages: [],
      status: item.status,
      priority: item.priority,
      progressPercent: item.progressPercent,
      upvoteCount: item.upvoteCount,
      reportType: item.reportType,
      urgentStatus: item.urgentStatus,
      categoryId,
      emergencyTypeId: item.emergencyTypeCode
        ? (emergencyByCode.get(item.emergencyTypeCode) ?? null)
        : null,
      citizenId: citizen.id,
      dispatcherId: item.status === 'PENDING' ? null : (dispatcher?.id ?? null),
      assignedAgencyId: item.agencyCode
        ? (agencyByCode.get(item.agencyCode) ?? null)
        : null,
      resolvedAt: item.status === 'RESOLVED' ? new Date() : null,
    });
    inserted++;
  }

  console.log(`Demo seed completed: ${inserted} new demo reports inserted.`);
} finally {
  await pool.end();
}
