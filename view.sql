USE FurnitureForU;
GO

--moce przerobowe na dany dzien
create view v_dailyCapacity as
select
	x.workDate,
	x.capacityHours,
	x.plannedHours,
	x.capacityHours - x.plannedHours as freeHours
from (
	select
		c.workDate,
		sum(e.maxHoursDaily) as capacityHours,
		isnull((select sum(s.plannedHours) from productionSchedule s
		        where s.workDate = c.workDate), 0) as plannedHours
	from workCalendar c
	cross join employees e
	where c.isWorkingDay = 1
	  and e.isEmployed = 1
	  and not exists (select 1 from employeeAbsences a
	                  where a.employeeId = e.Id and c.workDate between a.dateFrom and a.dateTo)
	group by c.workDate
) x;
GO


--ilosc godzin dla pracownika w danym dniu
create view v_employeeDailyLoad as
select
	e.Id as employeeId,
	e.firstName + N' ' + e.lastName as employeeName,
	s.workDate,
	e.maxHoursDaily,
	sum(s.plannedHours) as plannedHours,
	sum(isnull(s.workedHours, 0)) as workedHours
from productionSchedule s
join employees e on e.Id = s.employeeId
group by e.Id, e.firstName, e.lastName, s.workDate, e.maxHoursDaily;
GO

--postep zlecenia - godziny potrzebne, zaplanowane, przepracowane
create view v_productionProgress as
select
	pp.Id as productionPlanId,
	pp.productId,
	pp.quantity,
	cast(pp.quantity * pr.productionTimeInHours as decimal(10,2)) as requiredHours,
	isnull(sum(s.plannedHours), 0) as plannedHours,
	isnull(sum(s.workedHours), 0) as workedHours
from productionPlan pp
join products pr on pr.Id = pp.productId
left join productionSchedule s on s.productionPlanId = pp.Id
group by pp.Id, pp.productId, pp.quantity, pr.productionTimeInHours;
GO
