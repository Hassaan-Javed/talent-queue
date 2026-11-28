# TalentQueue – Find professionals who will get it done for you!

TalentQueue is a platform where recruiters (founders and tech managers) can post their requirements and get matched immediately with the most suitable specialists who can get things done for them. Simply enter the skills you require, your project duration, a short project description, and your project budget, and you will instantly be matched with freelancers based on the details you entered.

## Application Flows

There are 2 flows in the application.

### Recruiter Flow

1. A recruiter sees a list of freelancers ranked from most to least suitable. The recruiter can then choose to send an invitation.
2. The freelancer gets a notification, reads the project description, duration, and budget, and then accepts or declines the offer.
3. A three-way handshake then occurs, and the recruiter sees that the offer has been accepted. Upon approval, the recruiter's details are shared with the freelancer **or** the in-app messaging flow is enabled.

### Freelancer Flow

1. A freelancer scrolls through a list of job postings on their feed.
2. They can send a short brief on a job posting, and the recruiter can then see the list of interested freelancers along with their briefs.
3. The recruiter may approve the freelancer and they will receive recruiter information of messaging flow will open

## The Database-Heavy Part

The main feature of this application is client–freelancer matchmaking. Whenever a client posts a job, a specialised query is run on the database. Each attribute of a freelancer (skills, experience, availability, average project price, hourly rate, region if applicable, etc.) goes into a formula that gives them a score from 0.0 to 1.0, which decides their place in the ranking. This formula is still under construction.

### Potential Tables

- **freelancers**
- **recruiters**
- **skills**
- **job_postings**
- **messages**
- **recruiter_requests**
- **projects**

These are the potential tables, but there will probably be more.

## Why the Name?

Because we will be showing a queue of freelancers to each recruiter. The app will be mostly recruiter-centric.

## Database Clients

The client of this database will be a mobile application with 2 different interfaces: one for recruiters and one for freelancers.