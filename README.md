# NeoTex (Make your text shine✨)

  The main idea of this project is to create a web-based application that allows the user to access various NLP utilities. As an example of what could be integrated, the project contains an emojify functionality that adds matching emojis to a text. The project also contains a sentiment analysis tool, which can analyze arbitrary sentences and predict whether their sentiment is positive or negative. 

Usually, such applications will be completely implemented using imperative programming languages like JavaScript and Python. But in Neotex, the idea was to implement part of the project in a programming paradigm and part in another. Also, implementing neural networks for NLP tasks in both paradigms. 

The frontend and backend contain an account management system with a functionality to restore a lost password via email. This service has been implemented in Haskell. Furthermore, the sentiment analysis tool is a microservice built completely in Haskell, including defining and training the deep neural network at its core. While the neural network for emojify functionality is implemented using PyTorch, and the other part of the application is implemented in JavaScript. 

Application stack (Haskell, Java Script, Python, and PostgreSQL).

## Getting Started

This project uses Docker and Docker Compose. Ensure you have Docker and Docker Compose installed on your machine.    

1. Clone the repository.

2. Navigate to the project directory.

   ```bash
   cd Project
   ```

3. Create a `.env` file by copying the example file.
   ```
   cp .env.example .env
   ```
   Then, open the `.env` file and replace the placeholder values with your own secure credentials.

4. Pull the latest images for the services defined in the `docker-compose.yml` file.

   ```bash
   docker compose pull
   ```

4. Start the application using Docker Compose.

   ```bash
   docker compose up
   ```
   The `-d` flag runs the containers in detached mode.

5. Open your browser and navigate to `http://localhost` to access the application.

## API Endpoints

| Method | Endpoint         | Description                               | Authentication | Request Body                                           |
| :----- | :--------------- | :---------------------------------------- | :------------- | :----------------------------------------------------- |
| `POST` | `/user/signup`   | Creates a new user account.               | None           | `{ "name": "John", "email": "j@d.com", "password": "123" }` |
| `POST` | `/user/login`    | Logs in an existing user.                 | None           | `{ "email": "j@d.com", "password": "123" }`            |
| `POST` | `/text/emojify`          | Emojifies the provided text.                | Required       | `{"text":"I am so happy"}`                             |
| `GET`  | `/text/get-texts`        | Retrieves all texts for the logged-in user.   | Required       | None                                                   |
| `DELETE`| `/text/delete-text/:id`  | Deletes a specific text by its ID.          | Required       | None                                                   |
| `POST` | `/text/sentiment` | Classifies the sentiment of the provided text. | none       | `{"great"}` or `{"bad"}`                             |



# Hasktorch Sentiment Classification:

The project also contains a microservice for sentiment classification. It can be used from within NeoTex as well as stand-allone.

## Setup:

First, make sure that docker is installed and running on the system.

Download the docker image with
```
docker pull mickeyredecker/hasktorch-sentiment:latest
```

Then run the container using
```
docker run --rm -p 8080:8080 -it mickeyredecker/hasktorch-sentiment
```

## Using the microservice:

The microservice exposes an HTTP API. It can be called from other applications, e.g. curl:

Trigger training of the model:

```
curl -X POST http://localhost:8080/train
```

After training has finished, call the predict endpoint to classify a sentence into positive/negative:

Linux/MacOS:
```
curl -X POST http://localhost:8080/predict -H "Content-Type: application/json" -d '"Great"'
```

```
curl -X POST http://localhost:8080/predict -H "Content-Type: application/json" -d '"Bad"'
```
Windows CMD:
```
curl -X POST http://localhost:8080/predict -H "Content-Type: application/json" -d "\"Great\""
```

```
curl -X POST http://localhost:8080/predict -H "Content-Type: application/json" -d "\"Bad\""
```
