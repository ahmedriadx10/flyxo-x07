-- Query 1
select b.id as booking_id,u.name as attendee_name,e.id as event_id,e.title as event_title,tickets_booked,total_price,status from users as u
join bookings as b 
on u.id=b.attendee_id
join events as e
on b.event_id=e.id
order by booking_id asc


-- Query 2 
select id as event_id,title,category from events as e
where not exists (select 1 from bookings as b 
  where e.id=b.event_id) order by event_id asc


-- Query 3
select id as event_id,title,available_seats,price from events 
where category = 'tech' and available_seats>0 and date >= '2027-02-01 09:00:00+06' order by date asc,event_id asc


-- Query 4 
select e.id as event_id,e.title,count(*) as confirmed_bookings,sum(tickets_booked) as tickets_sold,sum(total_price) as revenue  from events as e 
  join bookings as b on e.id=b.event_id where status='confirmed' group by e.id,e.title having count(*)>2 order by revenue desc,event_id asc


