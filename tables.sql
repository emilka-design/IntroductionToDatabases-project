USE FurnitureForU;
GO

create table orderStatuses (
	Id int identity(1,1) primary key,
	code varchar(10) not null unique,
	check (len(code) > 0 and code collate Latin1_General_BIN not like '%[^A-Z0-9_]%'),
	statusName nvarchar(100) not null unique,
	check (len(trim(statusName)) > 0)
);

create table paymentStatuses (
	Id int identity(1,1) primary key,
	code varchar(10) not null unique,
	check (len(code) > 0 and code collate Latin1_General_BIN not like '%[^A-Z0-9_]%'),
	statusName nvarchar(100) not null unique,
	check (len(trim(statusName)) > 0)
);

create table paymentMethods (
	Id int identity(1,1) primary key,
	methodName nvarchar(100) not null unique,
	check (len(trim(methodName)) > 0)
);

create table deliveryMethods (
	Id int identity(1,1) primary key,
	code varchar(10) not null unique,
	check (len(code) > 0 and code collate Latin1_General_BIN not like '%[^A-Z0-9_]%'),
	methodName nvarchar(100) not null unique,
	check (len(trim(methodName)) > 0)
);

create table shipStatuses (
	Id int identity(1,1) primary key,
	code varchar(10) not null unique,
	check (len(code) > 0 and code collate Latin1_General_BIN not like '%[^A-Z0-9_]%'),
	statusName nvarchar(100) not null unique,
	check (len(trim(statusName)) > 0)
);

create table productionStatuses (
	Id int identity(1,1) primary key,
	code varchar(10) not null unique,
	check (len(code) > 0 and code collate Latin1_General_BIN not like '%[^A-Z0-9_]%'),
	statusName nvarchar(50) not null unique,
	check (len(trim(statusName)) > 0)
);

create table complaintStatuses (
	Id int identity(1,1) primary key,
	code varchar(10) not null unique,
	check (len(code) > 0 and code collate Latin1_General_BIN not like '%[^A-Z0-9_]%'),
	statusName nvarchar(50) not null unique,
	check (len(trim(statusName)) > 0)
);

create table categories (
	Id int identity(1,1) primary key,
	groupName nvarchar(50) not null,
	check (len(trim(groupName)) > 0)
);

create table subCategories (
	Id int identity(1,1) primary key,
	groupId int not null references categories(Id),
	subCategoryName nvarchar(50) unique not null,
	check (len(trim(subCategoryName)) > 0)
);

create table products (
	Id int identity(1,1) primary key,
	subCategoryId int not null references subCategories(Id),
	furnitureName nvarchar(100) not null unique,
	check (len(trim(furnitureName)) > 0),
	furniturePrice decimal(10, 2) not null,
	check (furniturePrice > 0),
	productionTimeInHours decimal(6,2) not null,
	check (productionTimeInHours > 0),
	numOfReserved int not null,
	check (numOfReserved >= 0),
	minimalAmount int not null,
	check (minimalAmount >= 0),
	deliveryTimeInDays int not null,
	check (deliveryTimeInDays >= 0),
	isAvailableForSale bit not null default 1
);

create table employees (
	Id int identity(1,1) primary key,
	firstName nvarchar(100) not null,
	check (len(trim(firstName)) > 0),
	middleName nvarchar(100) null,
	check (middleName is null or len(trim(middleName)) > 0),
	lastName nvarchar(100) not null,
	check (len(trim(lastName)) > 0),
	position nvarchar(100) not null,
	check (len(trim(position)) > 0),
	phoneNumber nvarchar(100) unique not null,
	check (len(trim(phoneNumber)) >= 9),
	email nvarchar(100) unique not null,
	check (email like N'%_@_%._%'),
	hourlyRate decimal(10,2) not null,
	check (hourlyRate > 0),
	maxHoursDaily decimal(4,2) default 8.00 not null,
	check (maxHoursDaily > 0 and maxHoursDaily <= 24),
	isEmployed bit default 1 not null
);

create table workCalendar (
	workDate date primary key,
	isWorkingDay bit not null default 1,
	note nvarchar(100) null
);

create table employeeAbsences (
	Id int identity(1,1) primary key,
	employeeId int not null references employees(Id),
	dateFrom date not null,
	dateTo date not null,
	check (dateTo >= dateFrom),
	reason nvarchar(100) not null,
	check (len(trim(reason)) > 0)
);

create table customers (
	Id int identity(1,1) primary key,
	customerType nvarchar(20) not null,
	check (customerType in (N'Prywatny', N'Firma')),
	firstName nvarchar(100) null,
	middleName nvarchar(100) null,
	lastName nvarchar(100) null,
	companyName nvarchar(100) null,
	nip nvarchar(10) null,
	check (nip is null or (len(nip) = 10 and nip not like N'%[^0-9]%')),
	phoneNumber nvarchar(20) unique not null,
	check (len(trim(phoneNumber)) >= 9),
	email nvarchar(100) unique not null,
	check (email like N'%_@_%._%'),
	street nvarchar(100) not null,
	check (len(trim(street)) > 0),
	postalCode nvarchar(10) not null,
	check (len(trim(postalCode)) >= 4),
	city nvarchar(100) not null,
	check (len(trim(city)) > 0),
	check (
		(customerType = N'Prywatny' and firstName is not null and lastName is not null and companyName is null and nip is null)
		or
		(customerType = N'Firma' and companyName is not null and nip is not null and firstName is null and lastName is null)
	)
);

create table discounts (
	Id int identity(1,1) primary key,
	discountType nvarchar(100) unique not null,
	check (len(trim(discountType)) > 0),
	minOrderAmount decimal(10,2) not null,
	check (minOrderAmount >= 0),
	discountInPercent decimal(4,2) not null,
	check (discountInPercent > 0 and discountInPercent <= 99.99),
	isAvailable bit default 1 not null
);

create table orders (
	Id int identity(1,1) primary key,
	customerId int not null references customers(Id),
	discountId int null references discounts(Id),
	orderDate date not null default getdate(),
	estimatedDeliveryDate date null,
	check (estimatedDeliveryDate is null or estimatedDeliveryDate >= orderDate),
	extraServiceIncluded bit not null default 0,
	extraServicePrice decimal(10,2) not null default 0,
	check ((extraServiceIncluded = 0 and extraServicePrice = 0) or (extraServiceIncluded = 1 and extraServicePrice >= 0)),
	orderStatusId int not null references orderStatuses(Id)
);

create table orderItems (
	Id int identity(1,1) primary key,
	orderId int not null references orders(Id),
	productId int not null references products(Id),
	unique(orderId, productId),
	quantity int not null,
	check (quantity > 0),
	unitPrice decimal(10, 2) not null,
	check (unitPrice > 0)
);

create table payments (
	Id int identity(1,1) primary key,
	orderId int not null references orders(Id),
	paidAmount decimal(10,2) not null,
	check (paidAmount > 0),
	paymentStatusId int not null references paymentStatuses(Id),
	paymentDate date default getDate(),
	paymentMethodId int not null references paymentMethods(Id)
);

create table shippingStatus (
	Id int identity(1,1) primary key,
	orderId int not null unique references orders(Id),
	deliveryMethodId int not null references deliveryMethods(Id),
	deliveryAddress nvarchar(200) not null,
	check (len(trim(deliveryAddress)) > 0),
	deliveryCost decimal(10,2) not null default 0,
	check (deliveryCost >= 0),
	shipDate date null,
	deliverDate date null,
	check (deliverDate is null or (shipDate is not null and deliverDate >= shipDate)),
	shipStatusId int not null references shipStatuses(Id)
);

create table productionPlan (
	Id int identity(1,1) primary key,
	productId int not null references products(Id),
	orderItemId int null references orderItems(Id),
	quantity int not null,
	check (quantity > 0),
	startDate date not null,
	plannedEndDate date not null,
	check (plannedEndDate >= startDate),
	productionStatusId int not null references productionStatuses(Id)
);

create table productionSchedule (
	Id int identity(1,1) primary key,
	productionPlanId int not null references productionPlan(Id),
	employeeId int not null references employees(Id),
	workDate date not null references workCalendar(workDate),
	unique (productionPlanId, employeeId, workDate),
	plannedHours decimal(4,2) not null,
	check (plannedHours > 0 and plannedHours <= 24),
	workedHours decimal(4,2) null,
	check (workedHours is null or (workedHours >= 0 and workedHours <= 24))
);

create table complaints (
	Id int identity(1,1) primary key,
	orderItemId int not null references orderItems(Id),
	reportDate date not null default getdate(),
	reason nvarchar(255) not null,
	check (len(trim(reason)) > 0),
	complaintStatusId int not null references complaintStatuses(Id),
	verdict nvarchar(100) null,
	check (verdict is null or len(trim(verdict)) > 0)
);
GO