# Diagrama Entidad-Relación (ERD) — CIN SEVEN

Base de datos relacional en **MySQL 8.4** gestionada mediante **AdonisJS 6 + Lucid ORM**.

```mermaid
erDiagram
    USERS ||--o| PROFILES : "tiene"
    USERS ||--o{ FAVORITES : "guarda"
    USERS ||--o{ REVIEWS : "escribe"
    USERS ||--o{ TICKETS : "compra"
    USERS ||--o{ NOTIFICATIONS : "recibe"
    CINEMAS ||--o{ HALLS : "contiene"
    TICKETS ||--o{ TICKET_SEATS : "bloquea"

    USERS {
        int id PK
        string email UK
        string password_hash
        enum role "user | admin"
        timestamp created_at
    }
    PROFILES {
        int id PK
        int user_id FK
        string display_name
    }
    FAVORITES {
        int user_id PK,FK
        int movie_id PK
        string movie_title
        string poster_path
    }
    CINEMAS {
        int id PK
        string slug UK
        string name
        string short_name
        string district
        string address
        boolean active
    }
    HALLS {
        int id PK
        int cinema_id FK
        string name
        string format
        int price
        int premium_surcharge
        json times
    }
    CINEMATIC_EVENTS {
        int id PK
        string title
        string category
        text description
        string event_date
        string venue_name
        int price
        boolean active
    }
    REVIEWS {
        int id PK
        int user_id FK
        int movie_id
        string author_name
        int rating
        text comment
    }
    NOTIFICATIONS {
        int id PK
        int user_id FK
        string title
        text message
        string kind
        boolean is_read
    }
    TICKETS {
        int id PK
        int user_id FK
        string code UK
        string event_key
        int movie_id
        string title
        json seats
        int total
        string payment_reference
    }
    TICKET_SEATS {
        string event_key PK
        string seat_id PK
        int ticket_id FK
    }
```
