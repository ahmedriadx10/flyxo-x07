# EventHive Event Booking System

## Project Overview
EventHive is a PostgreSQL database design and SQL reporting project for an event booking platform.  
It stores users, events, and bookings, and answers practical questions such as full booking history, which events have never received a booking, which upcoming tech events still have seats available, and how much revenue popular events have earned.

The project demonstrates relational database modeling (primary keys, foreign keys, and constraints) together with four core SQL query patterns: joins, existence checks, filtering, and grouping with aggregation.

---

## Design Considerations
- The database consists of three tables: `users`, `events`, and `bookings`.
- Both `attendee` and `organizer` roles can book tickets, and an organizer can only book tickets for events run by someone else.
- A user can book the same event more than once, and different events can share the same title.
- Roles (`attendee`, `organizer`) and booking statuses (`confirmed`, `cancelled`) use `CHECK` constraints instead of `ENUM` types, making allowed values easier to maintain and update later.
- Every booking stores `total_price` as a snapshot of the ticket price multiplied by `tickets_booked` at the time of booking, so later event price changes do not alter earlier booking records.
- `available_seats` always stays between `0` and `total_seats` (inclusive). Confirming a booking reduces availability, and cancelling restores seats while keeping the booking record in history.
- Cancelled bookings are excluded from ticket sales and revenue reports, but they still count as booking history.
- Passwords are stored as hashes, never as plain text.
- All three tables have a primary key named `id` and automatically populated `created_at` and `updated_at` timestamps, with `updated_at` refreshed whenever a row changes.
- Short table aliases (`u`, `e`, `b`) are used in queries for readability, and output column aliases match the exact required report names.

---

## Database Tables

### Users Table
Stores the people who organize or attend events on EventHive.

Attributes:
- `id` (Primary Key, auto-generated)
- `name` (required)
- `email` (Unique, required)
- `password` (required, hashed)
- `role` (`attendee` or `organizer`, default `attendee`, enforced with `CHECK`)
- `created_at`, `updated_at` (required, auto-populated; `updated_at` refreshed on update)

---

### Events Table
Stores the events created by organizers.

Attributes:
- `id` (Primary Key, auto-generated)
- `title` (required; not unique because different events can share a title)
- `description` (required)
- `category` (required)
- `date` (required, date and time with timezone)
- `location` (required)
- `total_seats` (required, must be greater than `0`)
- `available_seats` (required, starts equal to `total_seats`, must stay between `0` and `total_seats`)
- `price` (required, `0` or more, stored with two decimal places)
- `organizer_id` (Foreign Key referencing `users.id`, required)
- `created_at`, `updated_at` (required, auto-populated; `updated_at` refreshed on update)

---

### Bookings Table
Stores every ticket reservation made by a user for an event. It connects `users` and `events`.

Attributes:
- `id` (Primary Key, auto-generated)
- `event_id` (Foreign Key referencing `events.id`, required)
- `attendee_id` (Foreign Key referencing `users.id`, required)
- `tickets_booked` (required, at least `1`)
- `total_price` (required, `0` or more, two decimal places, fixed at booking time)
- `status` (`confirmed` or `cancelled`, default `confirmed`, enforced with `CHECK`)
- `created_at`, `updated_at` (required, auto-populated; `updated_at` refreshed on update)

---

## Table Relationships

| Relationship | Forward | Reverse | Meaning |
|---|:---:|:---:|---|
| User → Events | 1:N | N:1 | An organizer can run zero or more events. Each event belongs to one organizer. |
| User → Bookings | 1:N | N:1 | A user can make zero or more bookings. Each booking belongs to one user. |
| Event → Bookings | 1:N | N:1 | An event can receive zero or more bookings. Each booking is for one event. |
| Users ↔ Events (Attendance) | M:N | M:N | A user can attend many events, and an event can have many attendees. The `bookings` table acts as the junction table holding ticket quantity, price snapshot, and status. |

---

## ERD
[EventHive Database ERD (DrawSQL)](https://drawsql.app/teams/infinite-coder/diagrams/assignment-3-flyxo-db)

---

## queries.sql Explanation

All four PostgreSQL queries are written in `queries.sql`, in order, and each query is labeled with a comment (`-- Query 1` through `-- Query 4`).

---

### Query 1: INNER JOIN
**Requirement:**  
Return the booking ID, attendee's name, event ID, event title, ticket quantity, original booking total, and status for every booking (including cancelled ones), ordered by booking ID ascending.

**Explanation:**  
The query joins `users` (`u`) with `bookings` (`b`) on `u.id = b.attendee_id`, and then joins `events` (`e`) on `b.event_id = e.id` using `JOIN` (which performs an `INNER JOIN` in PostgreSQL).  
Because of the foreign keys, every booking maps to a valid attendee and a valid event, so no booking row is lost.  
Both `confirmed` and `cancelled` bookings are included, and `ORDER BY booking_id ASC` sorts them from lowest to highest ID.

---

### Query 2: NOT EXISTS
**Requirement:**  
Find events that have never received a booking, ordered by event ID ascending. An event with only cancelled bookings still counts as having booking history.

**Explanation:**  
For each event (`e`), the correlated subquery checks whether any row exists in `bookings` (`b`) where `e.id = b.event_id`.  
`NOT EXISTS` keeps the event only when no matching booking row is found at all.  
Because there is no status filter inside the subquery, an event with only cancelled bookings is still excluded from the result.

---

### Query 3: WHERE
**Requirement:**  
List `tech` events that have at least one available seat and start on or after `2027-02-01 09:00:00+06` (Dhaka time, inclusive), sorted by start time and then event ID ascending.

**Explanation:**  
Three conditions are combined with `AND` in the `WHERE` clause: `category = 'tech'`, `available_seats > 0`, and `date >= '2027-02-01 09:00:00+06'`.  
Using a fixed timestamp cutoff with the `+06` timezone offset ensures consistent results regardless of when or in what timezone the query runs.  
Events that are sold out or start before the cutoff are excluded, and `ORDER BY date ASC, event_id ASC` breaks any start-time ties by event ID.

---

### Query 4: GROUP BY and HAVING
**Requirement:**  
Report only events with more than two confirmed bookings, showing event ID, title, confirmed booking count, total tickets sold, and confirmed revenue. Keep events with the same title separate, sorted by highest revenue first and then smallest event ID first.

**Explanation:**  
`WHERE status = 'confirmed'` filters out cancelled bookings before grouping happens, because `WHERE` operates on individual rows.  
`GROUP BY e.id, e.title` creates one group per event ID, keeping distinct events that share the same title separate.  
`HAVING COUNT(*) > 2` then filters out grouped events with two or fewer confirmed bookings, because `HAVING` applies after aggregation (`COUNT` and `SUM`).  
Results are ordered by `revenue DESC, event_id ASC` so ties in revenue show the smaller event ID first.

---

## Key Features
- Clean three-table PostgreSQL schema with primary keys, foreign keys, and `CHECK` constraints
- Separate modeling of event organization (1:N) and event attendance (M:N via `bookings`)
- Historical `total_price` snapshot preserved at booking time
- Practical reporting using `INNER JOIN` (`JOIN`), `NOT EXISTS`, `WHERE`, `GROUP BY`, `HAVING`, `COUNT`, and `SUM`
- All four queries tested and verified in PostgreSQL against the assignment sample dataset (5 users, 7 events, 15 bookings)

---

## Viva Video

All four on-camera answers are recorded separately in order:

| Question | Topic | Video Link |
|---|---|---|
| Question 1 | Primary keys | [Viva Video 1](https://drive.google.com/file/d/1xpXdirP7CPkZZalUMTy9754A8kqx3JQt/view?usp=drive_link) |
| Question 2 | Foreign keys | [Viva Video 2](https://drive.google.com/file/d/1wAiEZc0sYwZ-RrKDLXtBpxiKF09YziHi/view?usp=drive_link) |
| Question 3 | Filtering (`WHERE` vs `HAVING`) | [Viva Video 3](https://drive.google.com/file/d/1FxYCdSm3lGYpcCNaYcSFcQCurEbK5_-v/view?usp=drive_link) |
| Question 4 | Joins (`INNER JOIN` vs `LEFT JOIN`) | [Viva Video 4](https://drive.google.com/file/d/1mRFiyNxVynz63qYZ-dwQOHMpe9e95y1o/view?usp=drive_link) |

---

## Conclusion
EventHive demonstrates how an event booking platform can be modeled cleanly with three related PostgreSQL tables and queried accurately using joins, existence checks, conditional filtering, and grouped revenue reports.
