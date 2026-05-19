-- phan 1: tao database va bang
create database baithuchanh;
use baithuchanh;

-- bang khach hang
create table guests (
    guest_id int primary key,
    full_name varchar(100) not null,
    email varchar(100) unique not null,
    phone varchar(15) not null,
    loyalty_points int default 0,
    check (loyalty_points >= 0)
);

-- bang thong tin chi tiet khach hang
create table guest_profiles (
    profile_id int primary key,
    guest_id int unique,
    address varchar(255) not null,
    birthday date not null,
    national_id varchar(20) unique not null,
    foreign key (guest_id) references guests(guest_id)
);

-- bang phong
create table rooms (
    room_id int primary key,
    room_name varchar(100) not null,
    room_type enum('Standard','Deluxe','Suite') not null,
    price_per_night decimal(12,2) not null,
    room_status enum('Available','Occupied','Maintenance') not null,
    check(price_per_night > 0)
);

-- bang dat phong
create table bookings (
    booking_id int primary key,
    guest_id int not null,
    room_id int not null,
    check_in_date datetime not null,
    check_out_date datetime not null,
    total_charge decimal(15,2),
    booking_status enum('Pending','Completed','Cancelled') not null,
    created_at datetime default current_timestamp,
    foreign key (guest_id) references guests(guest_id),
    foreign key (room_id) references rooms(room_id)
);

-- bang lich su phong
create table room_log (
    log_id int primary key,
    room_id int not null,
    action_type enum('Check-in','Check-out','Maintenance','Cancelled') not null,
    change_note varchar(255),
    logged_at datetime not null,
    foreign key (room_id) references rooms(room_id)
);

-- chen du lieu
-- guests
insert into guests
values
(1,'Nguyen Van A','anv@gmail.com','901234567',150),
(2,'Tran Thi B','btt@gmail.com','912345678',500),
(3,'Le Van C','cle@yahoo.com','922334455',0),
(4,'Pham Minh D','dpham@hotmail.com','933445566',1000),
(5,'Hoang Anh E','ehoang@gmail.com','944556677',20);

-- guest profiles
insert into guest_profiles
values
(101,1,'123 Le Loi, Q1, HCM','1990-05-15','1234'),
(102,2,'456 Nguyen Hue, Q1, HCM','1985-10-20','2345'),
(103,3,'789 Phan Chu Trinh, Da Nang','1995-12-01','3456'),
(104,4,'101 Hoang Hoa Tham, Ha Noi','1988-03-25','4567'),
(105,5,'202 Tran Hung Dao, Can Tho','2000-07-10','5678');

-- rooms
insert into rooms
values
(1,'Room 101','Standard',10000000,'Available'),
(2,'Room 202','Deluxe',5000000,'Occupied'),
(3,'Room 303','Suite',50000000,'Available'),
(4,'Room 104','Standard',1000000,'Occupied'),
(5,'Room 205','Deluxe',20000000,'Maintenance');

-- bookings
insert into bookings
(booking_id,guest_id,room_id,check_in_date,check_out_date,total_charge,booking_status)
values
(1001,1,2,'2023-11-15 10:30:00','2023-11-18 12:00:00',35500000,'Completed'),
(1002,2,3,'2023-12-01 14:20:00','2023-12-04 12:00:00',28000000,'Completed'),
(1003,1,1,'2024-01-10 09:15:00','2024-01-11 12:00:00',500000,'Pending'),
(1004,3,4,'2023-05-20 16:45:00','2023-05-22 12:00:00',7000000,'Cancelled'),
(1005,4,5,'2024-01-18 11:00:00','2024-01-20 12:00:00',1200000,'Completed');

-- room log
insert into room_log
values
(1,1,'Check-in','Guest checked in','2023-10-01 09:00:00'),
(2,1,'Check-out','Guest checked out','2023-11-15 12:00:00'),
(3,4,'Maintenance','Room reported as damaged','2023-11-20 10:30:00'),
(4,2,'Check-in','New guest arrival','2023-11-25 14:00:00'),
(5,3,'Maintenance','Schedule maintenance','2023-12-01 08:00:00');

-- cap nhat va xoa du lieu
-- cong pho diem cho khach dung gmail
update guests
set loyalty_points = loyalty_points + 200
where email like '%@gmail.com';

-- xoa log phong truoc ngay 10/11/2023
delete from room_log
where logged_at < '2023-11-10';


-- phan 2: truy van co ban
-- cau 1
select room_name,price_per_night,room_status
from rooms
where price_per_night > 1000000
or room_status = 'Maintenance'
or room_type = 'Suite';

-- cau 2
select full_name,email
from guests
where email like '%@gmail.com'
and loyalty_points between 50 and 300;

-- cau 3
select *
from bookings
order by total_charge desc
limit 3 offset 1;


-- phan 3: truy van nang cao
-- cau 1
select g.full_name,gp.national_id,b.booking_id,b.check_in_date,b.total_charge
from bookings b
inner join guests g on b.guest_id = g.guest_id
inner join guest_profiles gp on gp.guest_id = g.guest_id;

-- cau 2
select g.guest_id,g.full_name,sum(b.total_charge) as total_spending
from guests g
inner join bookings b on g.guest_id = b.guest_id
where b.booking_status = 'Completed'
group by g.guest_id,g.full_name
having sum(b.total_charge) > 20000000;

-- cau 3
select *
from rooms
where price_per_night =
(
    select max(r.price_per_night)
    from rooms r
    inner join bookings b on r.room_id = b.room_id
    where b.booking_status = 'Completed'
);


-- phan 4: index va view
-- cau 1: tao index
create index idx_booking_status_date
on bookings(
    booking_status,
    created_at
);

-- cau 2: tao view thong ke dat phong
create view vw_guest_booking_stats as
select
    g.full_name as guest_name,
    count(b.booking_id) as total_bookings,
    ifnull(sum(b.total_charge),0) as total_paid
from guests g
left join bookings b
    on g.guest_id = b.guest_id
    and b.booking_status <> 'Cancelled'
group by g.guest_id,g.full_name;

-- test xem view hoat dong dung khong
select *
from vw_guest_booking_stats;


-- phan 5: stored procedure
delimiter //

-- 1. lay tat ca cac phong
create procedure sp_get_all_rooms()
begin
    select *
    from rooms;
end //

-- test thu procedure lay het phong
call sp_get_all_rooms() //

-- 2. lay phong chi dinh theo id
create procedure sp_get_room_by_id
(
    in p_room_id int
)
begin
    select *
    from rooms
    where room_id = p_room_id;
end //

-- test thu lay phong id = 1
call sp_get_room_by_id(1) //

-- 3. sp de them phong moi
create procedure sp_insert_room
(
    in p_room_id int,
    in p_room_name varchar(100),
    in p_room_type varchar(50),
    in p_price decimal(12,2),
    in p_status varchar(50)
)
begin
    insert into rooms(room_id,room_name,room_type,price_per_night,room_status)
    values(p_room_id,p_room_name,p_room_type,p_price,p_status);
end //

-- test thu chen phong 6
call sp_insert_room(6,'Room 606','Suite',15000000,'Available') //

-- 4. sp de cap nhat thong tin phong
create procedure sp_update_room
(
    in p_room_id int,
    in p_room_name varchar(100),
    in p_room_type varchar(50),
    in p_price decimal(12,2),
    in p_status varchar(50)
)
begin
    update rooms
    set
        room_name = p_room_name,
        room_type = p_room_type,
        price_per_night = p_price,
        room_status = p_status
    where room_id = p_room_id;
end //

-- test update phong so 1
call sp_update_room(1,'VIP Room 101','Deluxe',25000000,'Occupied') //

-- 5. xoa phong kem kiem tra thong tin dat truoc
create procedure sp_delete_room(in p_room_id int)
begin
    declare room_booking_count int;
    select count(*)
    into room_booking_count
    from bookings
    where room_id = p_room_id;
    
    if room_booking_count > 0 then
        select 'Khong the xoa phong da co booking' as message;
    else
        delete from rooms
        where room_id = p_room_id;
        select 'Xoa phong thanh cong' as message;
    end if;
end //

-- test thu xoa phong id = 5
call sp_delete_room(5) //


-- cau 2: lay trang thai hien tai cua phong
create procedure sp_get_room_status(in p_room_id int)
begin
    declare v_status varchar(50);
    select room_status
    into v_status
    from rooms
    where room_id = p_room_id;
    
    if v_status = 'Available' then
        select 'Phong trong' as message;
    elseif v_status = 'Occupied' then
        select 'Dang co khach' as message;
    elseif v_status = 'Maintenance' then
        select 'Bao tri' as message;
    else
        select 'Khong tim thay phong' as message;
    end if;
end //

-- test kiem tra trang thai phong so 1
call sp_get_room_status(1) //


-- cau 3: xu ly huy booking bang transaction
create procedure sp_cancel_booking(in p_booking_id int)
begin
    declare v_room_id int;
    declare v_log_id int;
    
    start transaction;
    
    -- tim ma room_id tuong ung
    select room_id
    into v_room_id
    from bookings
    where booking_id = p_booking_id;

    -- lay ma log_id tu dong tang tiep theo
    select ifnull(max(log_id),0) + 1
    into v_log_id
    from room_log;

    -- doi trang thai booking sang huy
    update bookings
    set booking_status = 'Cancelled'
    where booking_id = p_booking_id;

    -- tra phong ve trang thai trong
    update rooms
    set room_status = 'Available'
    where room_id = v_room_id;

    -- chen du lieu vao nhat ky room_log
    insert into room_log(log_id,room_id,action_type,change_note,logged_at)
    values(v_log_id,v_room_id,'Cancelled','Booking cancelled',now());
    
    commit;
end //

delimiter ;

-- kiem tra lai quy trinh huy don dat phong
call sp_cancel_booking(1003);

-- truy van xem ket qua sau khi goi thu tuc
select * from bookings;
select * from rooms;
select * from room_log;