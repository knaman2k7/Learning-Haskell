import Control.Monad (forM_)
import Text.Read (readMaybe)

readLine :: Read a => IO a
readLine = fmap read getLine


-- Question 1
greet :: IO ()
greet = do
    putStrLn "Enter your name:"
    name <- getLine
    putStrLn "Enter your age:"
    age <- readLine
    putStrLn ( "Hello " ++ name ++ ", next year you will be " ++ show (age+1) )


-- Question 2
addNumbers :: IO Int
addNumbers = do
    x <- readLine
    y <- readLine
    pure (x+y)


-- Question 3
timesTable :: Int -> IO ()
timesTable num = do
    forM_ [1..12] prRes
    where
        prRes x = putStrLn ( (show num) ++ " x " ++ (show x) ++ " = " ++ (show (x*num)) )


-- Question 4
--fileStats :: FilePath -> IO ()


-- Question 5
getPositiveInt :: IO Int
getPositiveInt = do
    putStrLn "Enter a positive integer:"
    num <- getLine
    case readMaybe num of
        Just n | n > 0 -> pure n
        _ -> do
            print "Invalid Value"
            getPositiveInt






main :: IO ()
main = timesTable 5