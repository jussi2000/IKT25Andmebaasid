create table Author
(
Id int primary key,
FirstName nvarchar(50) not null,
LastName nvarchar(50) not null
)
select * from Author


create table Book
(
Id int primary key,
Title nvarchar(100) not null,
PublishedYear int
)
select * from Book


create table BookAuthor
(
BookId int not null foreign key references Book(Id),
AuthorId int not null foreign key references Author(Id),
primary key (BookId, AuthorId)
)
select * from BookAuthor


create table Student
(
Id int primary key,
Name nvarchar(50) not null,
Email nvarchar(50)
)
select * from Student


-- eksemplar
create table Copy
(
Id int primary key,
BookId int not null foreign key references Book(Id),
InventoryNumber nvarchar(20) not null
)
select * from Copy


create table Loan
(
Id int primary key,
StudentId int not null foreign key references Student(Id),
CopyId int not null foreign key references Copy(Id),
LoanDate date not null,
DueDate date not null,
ReturnDate date null -- tagastamata
)
select * from Loan


-- Näidisandmed:
-- autor
insert into Author (Id, FirstName, LastName)
values (1, 'Andrus', 'Kivirähk'),
(2, 'Jaan', 'Kross'),
(3, 'Neil', 'Gaiman'),
(4, 'Terry', 'Pratchett')


-- raamat
insert into Book (Id, Title, PublishedYear)
values (1, 'Rehepapp', 2000),
(2, 'Keisri hull', 1978),
(3, 'Good Omens', 1990),
(4, 'Mees, kes teadis ussisõnu', 2007)


-- raamatute, autorite seos
insert into BookAuthor (BookId, AuthorId)
values (1, 1),
(2, 2),
(3, 3),
(3, 4),
(4, 1)


-- õpilane
insert into Student (Id, Name, Email)
values (1, 'Mari Tamm', 'mari@tamm.ee'),
(2, 'Jaan Kask', 'jaan@kask.ee'),
(3, 'Liis Mägi', 'liis@magi.ee')


-- eksemplar
insert into Copy (Id, BookId, InventoryNumber)
values (1, 1, 'INV-001'),
(2, 1, 'INV-002'),
(3, 2, 'INV-003'),
(4, 3, 'INV-004'),
(5, 4, 'INV-005')


-- 6 laenutust
insert into Loan (Id, StudentId, CopyId, LoanDate, DueDate, ReturnDate)
values
-- õigeaegselt tagastatud
(1, 1, 1, '2026-10-01', '2026-10-15', '2026-10-14'),
(2, 2, 2, '2026-10-05', '2026-10-19', '2026-10-18'),
(4, 1, 4, '2026-10-20', '2026-11-03', '2026-11-01'),
-- tagastati pärast tähtaega
(3, 3, 3, '2026-10-10', '2026-10-24', '2026-11-02'),
-- tagastamata
(5, 2, 5, '2026-11-01', '2026-11-15', NULL),
(6, 3, 1, '2026-11-05', '2026-11-19', '2026-11-10')


-- raamat mitme autoriga
select b.Title, a.FirstName + ' ' + a.LastName as Author
from Book b
join BookAuthor ba on b.Id = ba.BookId
join Author a on a.Id = ba.AuthorId
order by b.Title

-- tagastamata laenutused
select * from Loan where ReturnDate is null

-- hilinenud laenutused (tagastatud pärast tähtaega)
select * from Loan where ReturnDate > DueDate

-- Kõik tagastatud raamatud
select * from Loan 
where ReturnDate is not null 
  and ReturnDate <= DueDate;
-- Ülesanne 4

--Praegu õpilaste käes olevad eksemplarid ja tagastustähtajad
 select c.InventoryNumber, b.Title, s.Name as Student, l.LoanDate, l.DueDate
from Loan l
join Copy c on c.Id = l.CopyId
join Book b on b.Id = c.BookId
join Student s on s.Id = l.StudentId
where l.ReturnDate is null
order by l.DueDate

--Õpilased, kellel on vähemalt üks hilinenud laenutus
select distinct s.Id, s.Name, s.Email
from Student s
join Loan l on s.Id = l.StudentId
where l.ReturnDate > l.DueDate
or (l.ReturnDate is null and l.DueDate < cast(getdate() as date))

--Kolm enim laenutatud raamatut
select top 3 b.Title, count(l.Id) as TimesBorrowed
from Book b
join Copy c on c.BookId = b.Id
join Loan l on l.CopyId = c.Id
group by b.Id, b.Title
order by TimesBorrowed desc, b.Title
