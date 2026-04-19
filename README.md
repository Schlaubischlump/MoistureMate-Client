# MoistureMate-Client

MoistureMate-Client is an iOS / iPadOS / macOS application for interacting with the [MoistureMateServer](https://github.com/Schlaubischlump/MoistureMate-Server).
The app is written entirely in SwiftUI and includes chart-based visualizations for humidity and temperature data. It allows you to:

- View historical and recent sensor data  
- Configure push notifications for threshold alerts  
- Manage server settings directly from the app  


## How do I use this?

### Step 1: Install the server

Install and configure the [MoistureMateServer](https://github.com/Schlaubischlump/MoistureMate-Server) on a machine within your home network.

Once set up, make sure you have:
- The server URL  
- A username and password for basic authentication  

You will need these credentials when configuring the client.

### Step 2: Provide data to the server

You’ll need a way to send sensor data to the server. Unfortunately, Apple does not provide a direct API to forward HomeKit sensor data (e.g., from a HomePod) to external services.

However, you can work around this limitation using the **Home app**:

1. Create a **Home Automation** (best trough the eve app)
2. Attach a **Shortcut** that runs periodically (e.g., every hour). While the home app can not create these periodic trigger, the eve app can. Just create a dummy automation there, that you then modify.
3. In the shortcut:
   - Read data from your HomeKit sensors (e.g., HomePod mini or other sensors)
   - Send the data to your server via a REST API request  

Make sure to include the **Basic Authentication header** in your request and the correct ids for homes and sensors. You get these in the json response when you create the home / sensor or you can copy them directly from this client app.

The automation will run on your home hub (e.g., Apple TV or HomePod), so it works independently of your phone.

### Step 3: Install and configure the app

Download, build, and install the app on your device.

On first launch, you will be prompted to:  
- Enter your server details    
- Configure push notifications for temperature and humidity thresholds  


## How does it work? 

The following image should summarize and explain the points I described above. 

![](Images/Architecture.png)


## Screenshots

There are currently no screenshots available.

I no longer have a need for monitoring humidity or temperature data in my home. That is, I can not take a screenshot anymore and I also no longer actively maintain this and the related project.
