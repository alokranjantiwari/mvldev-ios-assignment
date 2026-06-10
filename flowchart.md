```mermaid
flowchart TB
    subgraph presentation [Presentation]
        View[SwiftUI View]
        Store[Store State/Action]
        Coord[AppCoordinator]
    end

    subgraph data [Data]
        Repo[Repository]
        Mapper[Mapper]
    end

    subgraph domain [Domain]
        Entity[Entities]
        Proto[Repository Protocol]
    end

    subgraph infra [Infrastructure]
        Service[AQI / Geocoding / Booking Service]
        HTTP[AlamofireHTTPClient]
        Cache[AQICache / LocationCache]
    end

    View --> Store
    Store --> Repo
    Repo --> Proto
    Repo --> Service
    Repo --> Cache
    Service --> HTTP
    Mapper --> Entity
```
