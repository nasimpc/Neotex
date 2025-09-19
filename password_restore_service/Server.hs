{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE DeriveGeneric #-}

module Main where

import Web.Scotty
import Data.Aeson (FromJSON, ToJSON, Value(String, Number), object, (.=), encode, decode)
import GHC.Generics
import qualified Data.Text as T
import qualified Data.Text.Lazy as TL
import Data.Text.Encoding (encodeUtf8)
import qualified Data.Text.Encoding as TE
import Data.Text.Lazy (fromStrict)
import Network.Mail.SMTP (sendMailWithLogin')
import Network.Mail.Mime (simpleMail, Address(..))
import Database.PostgreSQL.Simple (Only(..), Connection, connectPostgreSQL, query, execute)
import Database.PostgreSQL.Simple.FromRow (FromRow(fromRow), field)
import Web.JWT (encodeSigned, decodeAndVerifySignature, hmacSecret, toVerify, JWTClaimsSet(..), ClaimsMap(..), intDate, stringOrURI, claims, JWT, VerifiedJWT)
import Data.Time.Clock (getCurrentTime, addUTCTime)
import Data.Time.Clock.POSIX (utcTimeToPOSIXSeconds)
import qualified Data.HashMap.Strict as HM
import qualified Data.Map as M
import Data.Maybe (listToMaybe, fromMaybe)
import Text.Read (readMaybe)
import qualified Data.ByteString.Char8 as BS
import Crypto.BCrypt (hashPasswordUsingPolicy, slowerBcryptHashingPolicy)
import System.Environment (getEnv)
import Control.Monad.IO.Class (liftIO)
import Network.HTTP.Types (status404, badRequest400, internalServerError500)
import Data.Monoid (mempty)
import Control.Exception (try, SomeException)


-- Define a simple data type for JSON responses
data User = User { userId :: Int, userName :: String } deriving (Show, Generic)
instance ToJSON User
instance FromJSON User

-- Define a data type for users from the database, matching the users table
data DbUser = DbUser
  { dbUserId    :: Int
  , dbUserName  :: T.Text
  , dbUserEmail :: T.Text
  } deriving (Show, Generic)

-- Make DbUser convertible to JSON
instance ToJSON DbUser

-- Make DbUser constructible from a database row
instance FromRow DbUser where
  fromRow = DbUser <$> field <*> field <*> field

-- Data types for request bodies
newtype ForgotPasswordRequest = ForgotPasswordRequest { email :: T.Text } deriving (Show, Generic)
instance FromJSON ForgotPasswordRequest

data ResetRequest = ResetRequest { token :: T.Text, password :: T.Text } deriving (Show, Generic)
instance FromJSON ResetRequest

-- Database functions

-- Create a database connection from environment variables
getDbConnection :: IO Connection
getDbConnection = do
  dbConnStr <- getEnv "DATABASE_URL"
  connectPostgreSQL (BS.pack dbConnStr)

-- Find user by email
findUserByEmail :: T.Text -> IO (Maybe DbUser)
findUserByEmail userEmail = do
  conn <- getDbConnection
  results <- query conn "SELECT id, name, email FROM \"Users\" WHERE email = ?" (Only userEmail)
  return $ listToMaybe (results :: [DbUser])
  
-- Update user password
updateUserPassword :: T.Text -> T.Text -> IO ()
updateUserPassword userEmail hashTxt = do
  conn <- getDbConnection
  _ <- execute conn "UPDATE \"Users\" SET password = ? WHERE email = ?" (hashTxt, userEmail)
  return ()

-- Email sending function

-- Send password reset email
sendPasswordResetEmail :: T.Text -> T.Text -> IO ()
sendPasswordResetEmail recipientEmail resetToken = do
  smtpHost <- getEnv "SMTP_HOST"
  smtpUser <- getEnv "SMTP_USERNAME"
  smtpPass <- getEnv "SMTP_PASSWORD"
  smtpPortStr <- getEnv "SMTP_PORT"
  domain <- getEnv "APP_DOMAIN"
  resetPath <- getEnv "RESET_LINK_PATH"

  let portNum = fromMaybe 1025 (readMaybe smtpPortStr :: Maybe Int)
      baseUrl = T.pack ("http://" <> domain)
      resetUrl = baseUrl <> T.pack resetPath <> "?token=" <> resetToken
      emailContent = TL.fromStrict $ "Click here to reset your password: " <> resetUrl
      emailPlainText = TL.fromStrict $ "Click the link to reset your password:\n" <> resetUrl
      fromEmail = "no-reply@" <> T.pack domain
  mail <- simpleMail
        (Address (Just "Password Reset Service") recipientEmail)
        (Address Nothing fromEmail)
        "Password Reset Request"
        emailContent
        emailPlainText
        []

  sendMailWithLogin' smtpHost (fromIntegral portNum) smtpUser smtpPass mail


-- JWT functions

-- Create a JWT for password reset
createResetToken :: T.Text -> T.Text -> IO T.Text
createResetToken secretKey userEmail = do
  now <- getCurrentTime
  let
    -- Token expires in 15 minutes
    expTime = addUTCTime (15 * 60) now
    claims = JWTClaimsSet
      { iss = Nothing
      , sub = Nothing
      , aud = Nothing
      , Web.JWT.exp = intDate $ utcTimeToPOSIXSeconds expTime
      , nbf = Nothing
      , iat = intDate $ utcTimeToPOSIXSeconds now
      , jti = Nothing
      , unregisteredClaims = ClaimsMap $ M.fromList [("email", String userEmail)]
      }
    secret = hmacSecret secretKey
  return $ encodeSigned secret mempty claims

-- Validate a JWT and get the user ID
validateResetToken :: T.Text -> T.Text -> IO (Maybe T.Text)
validateResetToken secretKey token = do
  let secret = hmacSecret secretKey
  case decodeAndVerifySignature (toVerify secret) token of
    Just verified -> case unregisteredClaims (claims verified) of
      ClaimsMap m -> case M.lookup "email" m of
        Just (String e) -> return $ Just e
        _ -> return Nothing
    Nothing -> return Nothing

-- Main application

main :: IO ()
main = do
  -- Get JWT secret from environment
  jwtSecret <- T.pack <$> getEnv "JWT_SECRET_KEY"

  scotty 3002 $ do
    -- A GET request that returns a sample user
    get "/hello" $ do
      -- liftIO $ putStrLn $ "test"
      json $ User { userId = 1, userName = "Haskell Fan" }

    -- Route to handle forgot password request
    post "/forgotpassword" $ do
      reqBody <- jsonData :: ActionM ForgotPasswordRequest
      let userEmail = email reqBody
      eUser <- liftIO $ try (findUserByEmail userEmail) :: ActionM (Either SomeException (Maybe DbUser))
      case eUser of
        Left err -> do
          liftIO $ putStrLn $ "DB error: " <> show err
          status internalServerError500
          json $ object ["error" .= ("Database error" :: String)]
        Right maybeUser -> do
          liftIO $ putStrLn "test3"
          case maybeUser of
            Just user -> do
              resetToken <- liftIO $ createResetToken jwtSecret (dbUserEmail user)
              liftIO $ sendPasswordResetEmail userEmail resetToken
              json $ object ["message" .= ("Password reset email sent" :: String)]
            Nothing -> do
              status status404
              json $ object ["error" .= ("User not found" :: String)]

    -- Route to handle password reset
    post "/reset" $ do
      reqBody <- jsonData :: ActionM ResetRequest
      let tok = token reqBody
          newPw = password reqBody
      
      maybeEmail <- liftIO $ validateResetToken jwtSecret tok
      case maybeEmail of
        Nothing -> do
          status badRequest400
          json $ object ["error" .= ("Invalid or expired token" :: String)]
        Just emailAddr -> do
          hashed <- liftIO $ hashPasswordUsingPolicy slowerBcryptHashingPolicy (encodeUtf8 newPw)
          case hashed of
            Nothing -> do
              status internalServerError500
              json $ object ["error" .= ("Internal error" :: String)]
            Just hashBs -> do
              let hashTxt = T.replace "$2y$" "$2b$" $ T.strip (TE.decodeUtf8 hashBs)
              liftIO $ updateUserPassword emailAddr hashTxt
              json $ object ["message" .= ("Password reset successfully" :: String)]